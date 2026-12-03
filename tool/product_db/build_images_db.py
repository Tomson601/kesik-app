"""Builds the bundled product image databases (assets/db/images/*.db).

Reads image URLs from assets/db/products_pl.db (see build_product_db.py),
downloads the 200 px front thumbnails from Open Food Facts (images are
CC BY-SA, openfoodfacts.org), re-encodes them to WebP at the same size and
stores them as BLOBs in several SQLite "shards" of up to ~24 MB each, so the
app never has to copy one huge file out of the APK.

Usage (requires `pip install pillow`):

    python tool/product_db/build_images_db.py --cache <dir> \
        --products assets/db/products_pl.db --out assets/db/images

Downloads are cached in <cache>/images and resumed on the next run.
The shard count is written to the `meta` table of products_pl.db
(`image_shards`), shard i holds barcodes with int(barcode) % shards == i.
"""

import argparse
import io
import math
import os
import sqlite3
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

USER_AGENT = "Kesik/0.1.0 (github.com/Tomson601)"
SHARD_BYTES = 24_000_000
WORKERS = 4  # be gentle with the Open Food Facts image server
WEBP_QUALITY = 80
MAX_SIDE = 200


def fetch(url: str, target: str) -> bool:
    if os.path.exists(target):
        return True
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                data = response.read()
            tmp = target + ".part"
            with open(tmp, "wb") as f:
                f.write(data)
            os.replace(tmp, target)
            return True
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return False
            time.sleep(2 ** attempt * (5 if e.code == 429 else 1))
        except Exception:
            time.sleep(2 ** attempt)
    return False


def to_webp(path: str):
    from PIL import Image

    try:
        with Image.open(path) as img:
            img = img.convert("RGB")
            img.thumbnail((MAX_SIDE, MAX_SIDE))
            out = io.BytesIO()
            img.save(out, "WEBP", quality=WEBP_QUALITY, method=6)
            return out.getvalue()
    except Exception:
        return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True)
    parser.add_argument("--products", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--pylib", help="extra sys.path entry for Pillow")
    args = parser.parse_args()
    if args.pylib:
        sys.path.insert(0, args.pylib)

    products = sqlite3.connect(args.products)
    items = products.execute(
        "SELECT barcode, image_url FROM products WHERE image_url IS NOT NULL"
    ).fetchall()
    cache = os.path.join(args.cache, "images")
    os.makedirs(cache, exist_ok=True)

    print(f"Downloading {len(items)} thumbnails (cached ones are skipped)...")
    done = ok = 0
    t = time.time()
    with ThreadPoolExecutor(WORKERS) as pool:
        futures = {
            pool.submit(fetch, url, os.path.join(cache, f"{code}.jpg")): code
            for code, url in items
        }
        for future in as_completed(futures):
            done += 1
            ok += future.result()
            if done % 1000 == 0:
                print(f"  {done}/{len(items)} ({time.time() - t:.0f}s)", flush=True)
    print(f"  downloaded {ok}/{len(items)}")

    print("Encoding WebP...")
    encoded = []
    for code, _ in items:
        path = os.path.join(cache, f"{code}.jpg")
        if os.path.exists(path):
            data = to_webp(path)
            if data:
                encoded.append((code, data))
    total = sum(len(d) for _, d in encoded)
    shards = max(1, math.ceil(total / SHARD_BYTES))
    print(f"  {len(encoded)} images, {total / 1e6:.1f} MB -> {shards} shards")

    os.makedirs(args.out, exist_ok=True)
    for name in os.listdir(args.out):
        if name.endswith(".db"):
            os.remove(os.path.join(args.out, name))
    dbs = []
    for i in range(shards):
        db = sqlite3.connect(os.path.join(args.out, f"products_pl_images_{i}.db"))
        db.execute("CREATE TABLE images (barcode TEXT PRIMARY KEY, data BLOB NOT NULL)")
        dbs.append(db)
    for code, data in encoded:
        dbs[int(code) % shards].execute("INSERT INTO images VALUES (?, ?)", (code, data))
    for db in dbs:
        db.commit()
        db.execute("VACUUM")
        db.close()

    products.executemany(
        "INSERT OR REPLACE INTO meta VALUES (?, ?)",
        [
            ("image_shards", str(shards)),
            ("image_count", str(len(encoded))),
            ("images_source", "Open Food Facts (CC BY-SA 3.0), openfoodfacts.org"),
        ],
    )
    products.commit()
    products.close()
    sizes = [
        os.path.getsize(os.path.join(args.out, f"products_pl_images_{i}.db")) / 1e6
        for i in range(shards)
    ]
    print("Shards (MB):", ", ".join(f"{s:.1f}" for s in sizes))


if __name__ == "__main__":
    main()
