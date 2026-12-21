"""Builds the generic foods list (assets/db/generic_foods.json) and fetches
the dish recognition model (assets/models/).

Sources:
- generic_foods.csv (this folder): curated foods and dishes with Polish
  names, each pointing at a USDA FoodData Central food (public domain,
  fdc.nal.usda.gov) for nutrition per 100 g. `usda` is F<fdc_id> for FNDDS
  (survey foods) or S<fdc_id> for SR Legacy. `labels` lists the classes of
  the recognition model that mean this food.
- fast_food_pl.csv (this folder): items of Polish fast-food chains, values
  per 100 g copied from the chains' official nutrition tables
  (see FAST_FOOD_SOURCES).
- stations_pl.csv (this folder): food sold at fuel stations, values per
  100 g copied from the chains' official nutrition tables (see
  STATION_SOURCES). Rows whose energy does not match the macros
  (4/4/9 kcal per g, +-15%) are rejected as copy errors.
- Google AIY Vision food classifier V1 (Apache 2.0), TFLite, 2024 classes.

Usage:

    python tool/generic_foods/build_generic_foods.py --cache <dir>

Downloads (USDA ~10 MB, model ~21 MB) go to <cache> and are reused.
Fails if a USDA id or a model label does not exist.
"""

import argparse
import csv
import io
import json
import os
import shutil
import sys
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
USER_AGENT = "Kesik/0.1.0 (github.com/Tomson601)"

USDA = {
    "F": "FoodData_Central_survey_food_csv_2024-10-31",
    "S": "FoodData_Central_sr_legacy_food_csv_2018-04",
}
USDA_URL = "https://fdc.nal.usda.gov/fdc-datasets/{}.zip"

MODEL_URL = (
    "https://tfhub.dev/google/lite-model/aiy/vision/classifier/food_V1/1"
    "?lite-format=tflite"
)
LABELS_URL = "https://www.gstatic.com/aihub/tfhub/labelmaps/aiy_food_V1_labelmap.csv"

FAST_FOOD_SOURCES = {
    "mcd": "McDonald's Polska, tabela wartości odżywczych (mcdonalds.pl, 11.2026)",
    "kfc": "KFC Polska, tabela wartości odżywczych (kfc.pl, 23.11.2026)",
}

STATION_SOURCES = {
    "circlek": "Circle K Polska, Food Information (foodinfo.circlekeurope.com/pl, 12.2026)",
    "bp": "BP Polska, Wild Bean Cafe: wykaz składników i alergenów oraz wartości odżywcze (bp.com, aktualizacja 07.12.2026)",
}

# Display name of each station chain (brand of its foods).
STATION_NAMES = {"circlek": "Circle K", "bp": "BP"}

# Bump when the JSON format or content changes (read by the app).
DATASET_VERSION = 2

# Nutrient ids: SR Legacy uses FDC ids, FNDDS uses the legacy numbers.
NUTRIENTS = {
    "kcal": ("1008", "208"),
    "protein": ("1003", "203"),
    "fat": ("1004", "204"),
    "carbs": ("1005", "205"),
}

CATEGORIES = {
    "soups", "mains", "sides", "salads", "breakfast", "baked", "desserts",
    "fruit", "vegetables", "dairy", "meat_fish", "grains", "extras",
    "fast_food", "stations",
}


def energy_mismatch(kcal, protein, fat, carbs):
    """True when kcal differs from 4p + 4c + 9f by more than 15%."""
    expected = 4 * protein + 4 * carbs + 9 * fat
    return abs(kcal - expected) > 0.15 * max(kcal, expected)


def download(url, path):
    if os.path.exists(path):
        return path
    print(f"Downloading {url}")
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request) as response, open(path + ".part", "wb") as out:
        shutil.copyfileobj(response, out)
    os.replace(path + ".part", path)
    return path


def usda_nutrients(cache, wanted):
    """{"F123": {"kcal": .., ...}} for the wanted ids."""
    by_dataset = {}
    for key in wanted:
        by_dataset.setdefault(key[0], set()).add(key[1:])
    ids_for = {}
    for name, ids in NUTRIENTS.items():
        for nutrient_id in ids:
            ids_for[nutrient_id] = name

    result = {}
    for prefix, fdc_ids in by_dataset.items():
        name = USDA[prefix]
        archive = download(USDA_URL.format(name), os.path.join(cache, name + ".zip"))
        with zipfile.ZipFile(archive) as z:
            with z.open(f"{name}/food.csv") as f:
                foods = {
                    row["fdc_id"]: row["description"]
                    for row in csv.DictReader(io.TextIOWrapper(f, "utf-8"))
                    if row["fdc_id"] in fdc_ids
                }
            missing = fdc_ids - foods.keys()
            if missing:
                sys.exit(f"Unknown USDA ids ({prefix}): {sorted(missing)}")
            with z.open(f"{name}/food_nutrient.csv") as f:
                for row in csv.DictReader(io.TextIOWrapper(f, "utf-8")):
                    nutrient = ids_for.get(row["nutrient_id"])
                    if nutrient and row["fdc_id"] in foods:
                        values = result.setdefault(prefix + row["fdc_id"], {})
                        values.setdefault(nutrient, float(row["amount"]))
        for fdc_id, description in foods.items():
            result.setdefault(prefix + fdc_id, {})["description"] = description
    return result


def model_labels(cache):
    path = download(LABELS_URL, os.path.join(cache, "aiy_food_V1_labelmap.csv"))
    with open(path, encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    labels = [row["name"] for row in rows]
    assert [int(row["id"]) for row in rows] == list(range(len(rows)))
    return labels


def split_labels(value):
    return [label for label in (value or "").split("|") if label]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--cache", required=True)
    parser.add_argument("--out", default=os.path.join(ROOT, "assets", "db", "generic_foods.json"))
    parser.add_argument("--models", default=os.path.join(ROOT, "assets", "models"))
    args = parser.parse_args()
    os.makedirs(args.cache, exist_ok=True)

    labels = model_labels(args.cache)
    known_labels = set(labels)

    with open(os.path.join(HERE, "generic_foods.csv"), encoding="utf-8") as f:
        generic = list(csv.DictReader(f))
    with open(os.path.join(HERE, "fast_food_pl.csv"), encoding="utf-8") as f:
        fast_food = list(csv.DictReader(f))
    with open(os.path.join(HERE, "stations_pl.csv"), encoding="utf-8") as f:
        stations = list(csv.DictReader(f))

    nutrients = usda_nutrients(args.cache, {row["usda"] for row in generic})

    foods = []
    errors = []
    seen_labels = {}
    for row in generic:
        values = nutrients[row["usda"]]
        if "kcal" not in values:
            errors.append(f"{row['id']}: no energy in USDA {row['usda']}")
        if row["category"] not in CATEGORIES:
            errors.append(f"{row['id']}: unknown category {row['category']}")
        row_labels = split_labels(row["labels"])
        for label in row_labels:
            if label not in known_labels:
                errors.append(f"{row['id']}: label not in model: {label}")
            elif label in seen_labels:
                errors.append(f"{row['id']}: label {label} also in {seen_labels[label]}")
            seen_labels[label] = row["id"]
        foods.append({
            "id": row["id"],
            "name": row["name"],
            "category": row["category"],
            "kcal": round(values.get("kcal", 0), 1),
            "protein": round(values.get("protein", 0), 2),
            "fat": round(values.get("fat", 0), 2),
            "carbs": round(values.get("carbs", 0), 2),
            "unit": row["unit"],
            "serving": float(row["serving"]),
            "labels": [label for label in row_labels if label in known_labels],
            "source": "usda",
            "usda": row["usda"],
        })
    for row in fast_food:
        foods.append({
            "id": row["id"],
            "name": row["name"],
            "brand": row["brand"],
            "category": "fast_food",
            "kcal": float(row["kcal"]),
            "protein": float(row["protein"]),
            "fat": float(row["fat"]),
            "carbs": float(row["carbs"]),
            "unit": "g",
            "serving": float(row["serving"]),
            "labels": [],
            "source": row["source"],
        })

    for row in stations:
        values = {k: float(row[k]) for k in ("kcal", "protein", "fat", "carbs")}
        if row["store"] not in STATION_NAMES or row["source"] not in STATION_SOURCES:
            errors.append(f"{row['id']}: unknown store/source")
        if energy_mismatch(**values):
            errors.append(f"{row['id']}: kcal does not match macros")
        foods.append({
            "id": row["id"],
            "name": row["name"],
            "brand": STATION_NAMES.get(row["store"]),
            "category": "stations",
            **values,
            "unit": "g",
            "serving": float(row["serving"]) if row["serving"] else None,
            "labels": [],
            "source": row["source"],
            "store": row["store"],
        })

    ids = [food["id"] for food in foods]
    duplicates = {i for i in ids if ids.count(i) > 1}
    if duplicates:
        errors.append(f"duplicate ids: {sorted(duplicates)}")
    if errors:
        sys.exit("\n".join(errors))

    data = {
        "version": DATASET_VERSION,
        "sources": {
            "usda": "USDA FoodData Central (FNDDS 2021-2023, SR Legacy), public domain",
            **FAST_FOOD_SOURCES,
            **STATION_SOURCES,
        },
        "foods": foods,
    }
    with open(args.out, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write("\n")

    os.makedirs(args.models, exist_ok=True)
    model = download(MODEL_URL, os.path.join(args.cache, "aiy_food_V1.tflite"))
    shutil.copyfile(model, os.path.join(args.models, "food_v1.tflite"))
    with open(os.path.join(args.models, "food_v1_labels.txt"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(labels) + "\n")

    mapped = len(seen_labels)
    print(f"{len(foods)} foods ({len(fast_food)} fast food, "
          f"{len(stations)} from stations), "
          f"{mapped} of {len(labels)} model classes mapped -> {args.out}")


if __name__ == "__main__":
    main()
