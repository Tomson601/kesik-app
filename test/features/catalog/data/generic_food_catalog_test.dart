import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/catalog/data/generic_food_catalog.dart';
import 'package:kesik/features/catalog/domain/generic_food.dart';
import 'package:kesik/features/stores/domain/store.dart';

const _json = '''
{
  "version": 1,
  "sources": {"usda": "USDA", "mcd": "McDonald's"},
  "foods": [
    {"id": "pierogi", "name": "Pierogi", "category": "mains", "kcal": 195,
     "protein": 5.3, "fat": 6.1, "carbs": 29.6, "unit": "g",
     "serving": 250, "labels": ["Pierogi", "Kalduny"], "source": "usda"},
    {"id": "jablko", "name": "Jabłko", "category": "fruit", "kcal": 52,
     "unit": "g", "serving": 180, "labels": ["Apple"]},
    {"id": "big-mac", "name": "Big Mac", "brand": "McDonald's",
     "category": "fast_food", "kcal": 247, "protein": 12.4, "fat": 12,
     "carbs": 21.4, "unit": "g", "serving": 216, "source": "mcd"},
    {"id": "barszcz", "name": "Barszcz czerwony", "category": "soups",
     "kcal": 40, "unit": "ml", "serving": 300}
  ]
}
''';

void main() {
  final catalog = GenericFoodCatalog.parse(_json);

  test('parses foods and sources', () {
    expect(catalog.foods, hasLength(4));
    expect(catalog.sources['mcd'], "McDonald's");
    final pierogi = catalog.byId('pierogi')!;
    expect(
      pierogi.nutriments,
      const Nutriments(kcal: 195, protein: 5.3, fat: 6.1, carbs: 29.6),
    );
    expect(pierogi.serving, 250);
    // Missing macros stay unknown, not 0.
    expect(catalog.byId('jablko')!.nutriments.protein, isNull);
    expect(catalog.byId('barszcz')!.unit.symbol, 'ml');
  });

  test('finds foods by product id and model label', () {
    expect(catalog.byProductId('g:pierogi')!.id, 'pierogi');
    expect(catalog.byProductId('pierogi'), isNull);
    expect(catalog.byProductId('5900000000000'), isNull);
    expect(catalog.byLabel('Kalduny')!.id, 'pierogi');
    expect(catalog.byLabel('Sushi'), isNull);
  });

  test('a food becomes a generic product with the g: id', () {
    final product = catalog.byId('big-mac')!.toProduct();
    expect(product.barcode, 'g:big-mac');
    expect(product.brand, "McDonald's");
    expect(product.source, ProductSource.generic);
    expect(product.servingQuantity, 216);
  });

  test('food json round trip', () {
    final food = catalog.byId('pierogi')!;
    final copy = GenericFood.fromJson(food.toJson());
    expect(copy.toJson(), food.toJson());
    expect(food.copyWith(name: 'Ruskie').name, 'Ruskie');
  });

  test('categories in display order and browsing by category', () {
    expect(catalog.categories, [
      FoodCategory.mains,
      FoodCategory.soups,
      FoodCategory.fastFood,
      FoodCategory.fruit,
    ]);
    expect(catalog.browse(FoodCategory.fruit).map((f) => f.id), ['jablko']);
    expect(catalog.browse().map((f) => f.id), [
      'barszcz',
      'big-mac',
      'jablko',
      'pierogi',
    ]);
  });

  test('search matches substrings, brands and lemmas', () {
    expect(catalog.search(['pierog']).map((f) => f.id), ['pierogi']);
    expect(catalog.search(['mcdonald']).map((f) => f.id), ['big-mac']);
    expect(catalog.search(['jablko']).map((f) => f.id), ['jablko']);
    expect(
      catalog
          .search(
            ['jablka'],
            lemmas: {
              'jablka': {'jablko'},
            },
          )
          .map((f) => f.id),
      ['jablko'],
    );
    expect(catalog.search(['barszcz', 'czerwony']), hasLength(1));
    expect(catalog.search(['barszcz', 'bialy']), isEmpty);
    expect(catalog.search(const []), isEmpty);
  });

  test('names starting with the query come first', () {
    final c = GenericFoodCatalog([
      const GenericFood(
        id: 'a',
        name: 'Zupa ogórkowa',
        category: FoodCategory.soups,
      ),
      const GenericFood(
        id: 'b',
        name: 'Ogórek kiszony',
        category: FoodCategory.vegetables,
      ),
    ]);
    expect(c.search(['ogor']).map((f) => f.id), ['b', 'a']);
  });

  group('bundled assets/db/generic_foods.json', () {
    final file = File(GenericFoodCatalog.asset);
    final bundled = GenericFoodCatalog.parse(file.readAsStringSync());

    test('has unique ids and labels', () {
      final ids = bundled.foods.map((f) => f.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
      final labels = [for (final f in bundled.foods) ...f.labels];
      expect(labels.toSet(), hasLength(labels.length));
      expect(bundled.foods.length, greaterThan(150));
    });

    test('every food has plausible values per 100 g and a portion', () {
      // Station tables give a portion only for some items; no guessed ones.
      for (final f in bundled.foods) {
        final n = f.nutriments;
        expect(n.kcal, isNotNull, reason: f.id);
        expect(n.kcal, inInclusiveRange(0, 900), reason: f.id);
        final grams = (n.protein ?? 0) + (n.fat ?? 0) + (n.carbs ?? 0);
        expect(grams, lessThanOrEqualTo(100.5), reason: f.id);
        if (f.category == FoodCategory.stations) {
          expect(storeById(f.store ?? ''), isNotNull, reason: f.id);
          expect(f.brand, storeById(f.store!)!.name, reason: f.id);
          final energy = 4 * n.protein! + 4 * n.carbs! + 9 * n.fat!;
          expect(
            (n.kcal! - energy).abs(),
            lessThanOrEqualTo(0.15 * (n.kcal! > energy ? n.kcal! : energy)),
            reason: f.id,
          );
        } else {
          expect(f.serving, isNotNull, reason: f.id);
          expect(f.store, isNull, reason: f.id);
        }
        expect(bundled.sources, contains(f.source), reason: f.id);
      }
    });

    test('has Polish fast food', () {
      final fastFood = bundled.browse(FoodCategory.fastFood);
      expect(
        fastFood.map((f) => f.brand).toSet(),
        containsAll(["McDonald's", 'KFC']),
      );
    });

    test('has food from fuel stations with store badges', () {
      final stations = bundled.browse(FoodCategory.stations);
      expect(stations.map((f) => f.store).toSet(), {'circlek', 'bp'});
      final product = stations.first.toProduct();
      expect(product.stores, [stations.first.store]);
      expect(
        bundled.search(const [], store: 'bp').every((f) => f.store == 'bp'),
        isTrue,
      );
      expect(
        bundled.search(const ['zapiekanka'], store: 'circlek'),
        isNotEmpty,
      );
    });

    test('labels exist in the model label file', () {
      final modelLabels = File('assets/models/food_v1_labels.txt')
          .readAsLinesSync()
          .toSet();
      for (final f in bundled.foods) {
        for (final label in f.labels) {
          expect(modelLabels, contains(label), reason: f.id);
        }
      }
      expect(jsonDecode(file.readAsStringSync())['version'], 2);
    });
  });
}
