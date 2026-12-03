"""Builds the bundled offline product database (assets/db/products_pl.db).

Source: Open Food Facts product database (ODbL), daily CSV export
(static.openfoodfacts.org/data). Only products sold in Poland with a name
and energy value are kept, with the fields the app needs (per 100 g/ml).

Usage (requires `pip install duckdb`):

    python tool/product_db/build_product_db.py --cache <dir> --out assets/db/products_pl.db

Step 1 downloads the CSV export (~1.5 GB, one request) to <cache>.
Step 2 extracts the Polish subset to <cache>/off_pl.parquet.
Step 3 writes the SQLite file. Delete the cache to refresh the data.
"""

import argparse
import os
import re
import sqlite3
import sys
import time
import unicodedata

CSV_URL = "https://static.openfoodfacts.org/data/en.openfoodfacts.org.products.csv.gz"
USER_AGENT = "Kesik/0.1.0 (github.com/Tomson601)"

# Bump together with `bundledDbVersion` in lib/core/db/bundled_products_db.dart.
DATASET_VERSION = 1

EXTRACT_SQL = """
COPY (
  SELECT
    code,
    product_name,
    brands,
    quantity,
    product_quantity,
    serving_quantity,
    categories_tags,
    "energy-kcal_100g" AS kcal,
    "energy-kj_100g" AS kj,
    energy_100g AS energy,
    proteins_100g AS protein,
    fat_100g AS fat,
    carbohydrates_100g AS carbs,
    unique_scans_n
  FROM read_csv('{src}', delim = '\t', quote = '', escape = '', header = true,
                all_varchar = true, ignore_errors = true, null_padding = true,
                max_line_size = 10000000, parallel = false)
  WHERE list_contains(string_split(countries_tags, ','), 'en:poland')
) TO '{out}' (FORMAT parquet)
"""

TRANSFORM_SQL = """
SELECT
  code,
  trim(product_name) AS name,
  trim(split_part(brands, ',', 1)) AS brand,
  try_cast(kcal AS DOUBLE) AS kcal,
  try_cast(kj AS DOUBLE) AS kj,
  try_cast(energy AS DOUBLE) AS energy,
  try_cast(protein AS DOUBLE) AS protein,
  try_cast(fat AS DOUBLE) AS fat,
  try_cast(carbs AS DOUBLE) AS carbs,
  try_cast(product_quantity AS DOUBLE) AS package_quantity,
  lower(coalesce(quantity, '')) AS quantity_text,
  try_cast(serving_quantity AS DOUBLE) AS serving_quantity,
  list_contains(string_split(coalesce(categories_tags, ''), ','), 'en:beverages')
    AS is_beverage,
  coalesce(try_cast(unique_scans_n AS INTEGER), 0) AS popularity
FROM read_parquet('{src}')
WHERE product_name IS NOT NULL AND trim(product_name) <> ''
  AND regexp_matches(code, '^[0-9]{{8,14}}$')
ORDER BY popularity DESC
"""

ML_QUANTITY = re.compile(r"\d\s*(ml|l|cl|dl)\b")


def download(url: str, target: str) -> None:
    import urllib.request

    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    tmp = target + ".part"
    with urllib.request.urlopen(request) as response, open(tmp, "wb") as out:
        total = int(response.headers.get("Content-Length") or 0)
        done = 0
        last = 0
        while chunk := response.read(1 << 20):
            out.write(chunk)
            done += len(chunk)
            if total and done - last > 100 << 20:
                last = done
                print(f"  {done / total:.0%}", flush=True)
    os.replace(tmp, target)


def normalize(text: str) -> str:
    """Lowercase, strip Polish diacritics and punctuation (must match
    `normalizeForSearch` in lib/features/search/domain/search_text.dart)."""
    text = text.lower().replace("ł", "l")
    text = unicodedata.normalize("NFKD", text)
    text = "".join(c for c in text if not unicodedata.combining(c))
    text = re.sub(r"[^a-z0-9]+", " ", text)
    return " ".join(text.split())


def valid(value, upper):
    if value is None:
        return None
    try:
        v = float(value)
    except (TypeError, ValueError):
        return None
    if v != v or v < 0 or v > upper:  # NaN, negative or implausible
        return None
    return round(v, 2)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--pylib", help="extra sys.path entry for duckdb")
    args = parser.parse_args()
    if args.pylib:
        sys.path.insert(0, args.pylib)
    import duckdb

    os.makedirs(args.cache, exist_ok=True)
    csv_path = os.path.join(args.cache, "off_products.csv.gz").replace("\\", "/")
    subset = os.path.join(args.cache, "off_pl.parquet").replace("\\", "/")
    con = duckdb.connect()

    if not os.path.exists(subset):
        if not os.path.exists(csv_path):
            print("Downloading OFF CSV export...", flush=True)
            download(CSV_URL, csv_path)
        t = time.time()
        print("Extracting Polish products...", flush=True)
        tmp = subset + ".tmp"
        con.execute(EXTRACT_SQL.format(src=csv_path, out=tmp))
        os.replace(tmp, subset)
        print(f"  done in {time.time() - t:.0f}s", flush=True)

    rows = con.execute(TRANSFORM_SQL.format(src=subset)).fetchall()
    cols = [d[0] for d in con.description]
    print(f"Candidates: {len(rows)}", flush=True)

    if os.path.exists(args.out):
        os.remove(args.out)
    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    db = sqlite3.connect(args.out)
    db.executescript(
        """
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
        CREATE TABLE products (
          barcode TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          brand TEXT,
          search_text TEXT NOT NULL,
          kcal REAL,
          protein REAL,
          fat REAL,
          carbs REAL,
          unit TEXT NOT NULL,
          package_quantity REAL,
          serving_quantity REAL,
          popularity INTEGER NOT NULL
        );
        """
    )

    kept = 0
    seen = set()
    for row in rows:
        r = dict(zip(cols, row))
        code = r["code"]
        if code in seen:
            continue
        kcal = valid(r["kcal"], 950)
        if kcal is None:
            kj = valid(r["kj"], 4000) or valid(r["energy"], 4000)
            kcal = round(kj / 4.184, 1) if kj is not None else None
        if kcal is None:
            continue  # energy is required for a useful offline entry
        name = " ".join(r["name"].split())[:120]
        brand = (r["brand"] or "").strip()[:60] or None
        is_ml = bool(ML_QUANTITY.search(r["quantity_text"])) or r["is_beverage"]
        package = valid(r["package_quantity"], 100000)
        serving = valid(r["serving_quantity"], 100000)
        db.execute(
            "INSERT INTO products VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
            (
                code,
                name,
                brand,
                normalize(f"{name} {brand or ''}"),
                kcal,
                valid(r["protein"], 100),
                valid(r["fat"], 100),
                valid(r["carbs"], 100),
                "ml" if is_ml else "g",
                package if package else None,
                serving if serving else None,
                int(r["popularity"] or 0),
            ),
        )
        seen.add(code)
        kept += 1

    db.executemany(
        "INSERT INTO meta VALUES (?, ?)",
        [
            ("version", str(DATASET_VERSION)),
            ("built_at", time.strftime("%Y-%m-%d")),
            ("source", "Open Food Facts (ODbL), openfoodfacts.org"),
            ("count", str(kept)),
        ],
    )
    db.execute("CREATE INDEX idx_products_popularity ON products(popularity DESC)")
    db.commit()
    db.execute("VACUUM")
    db.close()
    size = os.path.getsize(args.out) / 1e6
    print(f"Wrote {kept} products to {args.out} ({size:.1f} MB)")


if __name__ == "__main__":
    main()
