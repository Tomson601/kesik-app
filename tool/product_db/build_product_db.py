"""Builds the bundled offline product database (assets/db/products_pl.db).

Sources:
- Open Food Facts product database (ODbL), daily CSV export
  (static.openfoodfacts.org/data). Only products sold in Poland with a name
  and energy value are kept, with the fields the app needs (per 100 g/ml),
  ingredients and the front image URL.
- stores.json (this folder): store badges. A product gets a store when its
  OFF `stores` field names the chain, or when one of its brands is a
  private label listed on the chain's own website.
- PoliMorf (BSD 2-clause, zil.ipipan.waw.pl/PoliMorf): Polish inflection
  dictionary, used so that search matches any grammatical form
  ("masłem" -> "masło").

Usage (requires `pip install duckdb`):

    python tool/product_db/build_product_db.py --cache <dir> --out assets/db/products_pl.db

Downloads go to <cache> (CSV ~1.5 GB, PoliMorf ~37 MB) and are reused;
delete the cache to refresh the data. Product images are built separately by
build_images_db.py from the image URLs stored here.
"""

import argparse
import gzip
import json
import os
import re
import sqlite3
import sys
import time
import unicodedata
from collections import defaultdict

CSV_URL = "https://static.openfoodfacts.org/data/en.openfoodfacts.org.products.csv.gz"
POLIMORF_URL = (
    "https://zil.ipipan.waw.pl/PoliMorf"
    "?action=AttachFile&do=get&target=PoliMorf-0.6.7.tab.gz"
)
USER_AGENT = "Kesik/0.1.0 (github.com/Tomson601)"

# Bump together with `bundledDbVersion` in lib/core/db/bundled_products_db.dart.
DATASET_VERSION = 3

EXTRACT_SQL = """
COPY (
  SELECT
    code,
    product_name,
    brands,
    stores,
    quantity,
    product_quantity,
    serving_quantity,
    categories_tags,
    ingredients_text,
    image_small_url,
    "energy-kcal_100g" AS kcal,
    "energy-kj_100g" AS kj,
    energy_100g AS energy,
    proteins_100g AS protein,
    fat_100g AS fat,
    carbohydrates_100g AS carbs,
    unique_scans_n
  FROM read_csv('{src}', delim = '\\t', quote = '', escape = '', header = true,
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
  brands AS all_brands,
  stores,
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
  ingredients_text,
  image_small_url,
  coalesce(try_cast(unique_scans_n AS INTEGER), 0) AS popularity
FROM read_parquet('{src}')
WHERE product_name IS NOT NULL AND trim(product_name) <> ''
  AND regexp_matches(code, '^[0-9]{{8,14}}$')
ORDER BY popularity DESC
"""

ML_QUANTITY = re.compile(r"\d\s*(ml|l|cl|dl)\b")
IMAGE_URL = re.compile(r"^https://images\.openfoodfacts\.org/images/products/\S+$")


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


def load_stores():
    """Returns (alias -> store id, brand -> store id, store ids in order)."""
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "stores.json")
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    stores = data["stores"]
    # None: a longer name of another chain, stops the alias lookup.
    aliases, brands = {name: None for name in data["ignore"]}, {}
    for store in stores:
        for alias in store["aliases"]:
            assert normalize(alias) == alias, alias
            aliases[alias] = store["id"]
        for brand in store["brands"]:
            assert normalize(brand) == brand, brand
            assert brand not in brands, brand
            brands[brand] = store["id"]
    return aliases, brands, [s["id"] for s in stores]


def match_stores(stores_text, brands_text, aliases, brands, order):
    """Store ids for a product, in the order of stores.json."""
    found = set()
    for value in (stores_text or "").split(","):
        words = normalize(value).split()
        # An alias matches the whole value or its leading words
        # ("lidl", "lidl polska", "carrefour express").
        for n in range(len(words), 0, -1):
            prefix = " ".join(words[:n])
            if prefix in aliases:
                if aliases[prefix]:
                    found.add(aliases[prefix])
                break
    for value in (brands_text or "").split(","):
        store = brands.get(normalize(value))
        if store:
            found.add(store)
    return [s for s in order if s in found]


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


def clean_text(value, limit):
    if not value:
        return None
    text = " ".join(str(value).split())
    return text[:limit] or None


def read_polimorf(path):
    """Yields (normalized form, normalized lemma) pairs."""
    with gzip.open(path, "rt", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.split("\t")
            if len(parts) < 2:
                continue
            form, lemma = normalize(parts[0]), normalize(parts[1])
            # Single words only; skip multi-word and numeric entries.
            if form and lemma and " " not in form and " " not in lemma:
                yield form, lemma


def build_lemmas(polimorf_path, vocabulary):
    """Returns (word -> lemmas for vocabulary words,
    form -> lemmas for every form of those lemmas)."""
    word_lemmas = defaultdict(set)
    for form, lemma in read_polimorf(polimorf_path):
        if form in vocabulary:
            word_lemmas[form].add(lemma)
    lemmas = set().union(*word_lemmas.values()) if word_lemmas else set()

    form_lemmas = defaultdict(set)
    for form, lemma in read_polimorf(polimorf_path):
        if lemma in lemmas:
            form_lemmas[form].add(lemma)
    return word_lemmas, form_lemmas


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--pylib", help="extra sys.path entry for duckdb")
    parser.add_argument(
        "--keep-images-from",
        help="earlier products_pl.db whose image pack (image_* meta) stays "
        "valid; images are looked up by barcode",
    )
    args = parser.parse_args()
    if args.pylib:
        sys.path.insert(0, args.pylib)
    import duckdb

    os.makedirs(args.cache, exist_ok=True)
    csv_path = os.path.join(args.cache, "off_products.csv.gz").replace("\\", "/")
    subset = os.path.join(args.cache, f"off_pl_v{DATASET_VERSION}.parquet").replace(
        "\\", "/"
    )
    polimorf = os.path.join(args.cache, "PoliMorf-0.6.7.tab.gz")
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

    if not os.path.exists(polimorf):
        print("Downloading PoliMorf...", flush=True)
        download(POLIMORF_URL, polimorf)

    aliases, store_brands, store_order = load_stores()
    rows = con.execute(TRANSFORM_SQL.format(src=subset)).fetchall()
    cols = [d[0] for d in con.description]
    print(f"Candidates: {len(rows)}", flush=True)

    products = []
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
        image = r["image_small_url"]
        stores = match_stores(
            r["stores"], r["all_brands"], aliases, store_brands, store_order
        )
        products.append(
            {
                "barcode": code,
                "name": name,
                "brand": brand,
                "search_text": normalize(f"{name} {brand or ''}"),
                "kcal": kcal,
                "protein": valid(r["protein"], 100),
                "fat": valid(r["fat"], 100),
                "carbs": valid(r["carbs"], 100),
                "unit": "ml" if is_ml else "g",
                "package_quantity": package or None,
                "serving_quantity": serving or None,
                "ingredients": clean_text(r["ingredients_text"], 4000),
                "image_url": image if image and IMAGE_URL.match(image) else None,
                "popularity": int(r["popularity"] or 0),
                "stores": ",".join(stores) or None,
            }
        )
        seen.add(code)

    vocabulary = {
        w for p in products for w in p["search_text"].split() if not w.isdigit()
    }
    t = time.time()
    print(f"Lemmatizing {len(vocabulary)} words with PoliMorf...", flush=True)
    word_lemmas, form_lemmas = build_lemmas(polimorf, vocabulary)
    print(
        f"  {len(word_lemmas)} words known, {len(form_lemmas)} forms "
        f"({time.time() - t:.0f}s)",
        flush=True,
    )

    for p in products:
        lemmas = []
        for word in p["search_text"].split():
            for lemma in sorted(word_lemmas.get(word, {word})):
                if lemma not in lemmas:
                    lemmas.append(lemma)
        # Leading/trailing spaces allow word-prefix matching: LIKE '% lemma%'.
        p["search_lemmas"] = " " + " ".join(lemmas) + " "

    image_meta = []
    if args.keep_images_from:
        old = sqlite3.connect(args.keep_images_from)
        image_meta = old.execute(
            "SELECT key, value FROM meta WHERE key LIKE 'image%'"
        ).fetchall()
        old.close()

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
          search_lemmas TEXT NOT NULL,
          kcal REAL,
          protein REAL,
          fat REAL,
          carbs REAL,
          unit TEXT NOT NULL,
          package_quantity REAL,
          serving_quantity REAL,
          ingredients TEXT,
          image_url TEXT,
          popularity INTEGER NOT NULL,
          -- Comma separated store ids (tool/product_db/stores.json).
          stores TEXT
        );
        -- Inflected form -> space separated lemmas. Forms that are their own
        -- only lemma are omitted (the query word is used as is then).
        CREATE TABLE word_forms (form TEXT PRIMARY KEY, lemmas TEXT NOT NULL)
          WITHOUT ROWID;
        """
    )
    columns = [
        "barcode", "name", "brand", "search_text", "search_lemmas", "kcal",
        "protein", "fat", "carbs", "unit", "package_quantity",
        "serving_quantity", "ingredients", "image_url", "popularity", "stores",
    ]
    db.executemany(
        f"INSERT INTO products ({', '.join(columns)}) "
        f"VALUES ({', '.join('?' * len(columns))})",
        [tuple(p[c] for c in columns) for p in products],
    )
    db.executemany(
        "INSERT INTO word_forms VALUES (?, ?)",
        [
            (form, " ".join(sorted(lemmas)))
            for form, lemmas in form_lemmas.items()
            if lemmas != {form}
        ],
    )
    db.executemany(
        "INSERT INTO meta VALUES (?, ?)",
        [
            ("version", str(DATASET_VERSION)),
            ("built_at", time.strftime("%Y-%m-%d")),
            ("source", "Open Food Facts (ODbL), openfoodfacts.org"),
            ("lemmas", "PoliMorf 0.6.7 (BSD-2-Clause)"),
            ("count", str(len(products))),
            *image_meta,
        ],
    )
    db.execute("CREATE INDEX idx_products_popularity ON products(popularity DESC)")
    db.commit()
    db.execute("VACUUM")
    db.close()
    size = os.path.getsize(args.out) / 1e6
    with_img = sum(1 for p in products if p["image_url"])
    with_ing = sum(1 for p in products if p["ingredients"])
    per_store = defaultdict(int)
    for p in products:
        for store in (p["stores"] or "").split(","):
            if store:
                per_store[store] += 1
    print("Products per store: " + ", ".join(
        f"{s} {per_store.get(s, 0)}" for s in store_order))
    print(
        f"Wrote {len(products)} products ({with_ing} with ingredients, "
        f"{with_img} with image URL) to {args.out} ({size:.1f} MB)"
    )


if __name__ == "__main__":
    main()
