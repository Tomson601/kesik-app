import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/features/product/data/off_product_parser.dart';

void main() {
  group('parseOffProductResponse', () {
    test('parses a complete product', () {
      final product = parseOffProductResponse({
        'code': '5900512300016',
        'status': 1,
        'product': {
          'product_name': 'Natural yoghurt',
          'product_name_pl': 'Jogurt naturalny',
          'brands': 'Mleczarnia, Grupa Mleczna',
          'ingredients_text_pl': 'mleko, żywe kultury bakterii',
          'ingredients_text': 'milk, live cultures',
          'image_front_small_url': 'https://images.example/front.jpg',
          'nutriments': {
            'energy-kcal_100g': 61,
            'proteins_100g': 4.3,
            'fat_100g': 3,
            'carbohydrates_100g': 4.6,
          },
        },
      }, barcode: '5900512300016');

      expect(product, isNotNull);
      expect(product!.barcode, '5900512300016');
      expect(product.name, 'Jogurt naturalny');
      expect(product.brand, 'Mleczarnia');
      expect(product.ingredients, 'mleko, żywe kultury bakterii');
      expect(product.imageUrl, 'https://images.example/front.jpg');
      expect(
        product.nutriments,
        const Nutriments(kcal: 61, protein: 4.3, fat: 3, carbs: 4.6),
      );
    });

    test('falls back to generic name and ingredients', () {
      final product = parseOffProductResponse({
        'status': 1,
        'product': {
          'product_name': 'Crackers',
          'product_name_pl': '',
          'ingredients_text': 'wheat flour',
        },
      }, barcode: '123');

      expect(product!.name, 'Crackers');
      expect(product.ingredients, 'wheat flour');
      expect(product.barcode, '123');
    });

    test('missing fields stay null, never 0', () {
      final product = parseOffProductResponse({
        'status': 1,
        'product': <String, dynamic>{},
      }, barcode: '123');

      expect(product!.name, isNull);
      expect(product.brand, isNull);
      expect(product.imageUrl, isNull);
      expect(product.nutriments.isEmpty, isTrue);
    });

    test('accepts numeric strings with comma or dot', () {
      final product = parseOffProductResponse({
        'status': 1,
        'product': {
          'nutriments': {
            'energy-kcal_100g': '250',
            'proteins_100g': '12,5',
            'fat_100g': '7.25',
            'carbohydrates_100g': 'n/a',
          },
        },
      }, barcode: '1');

      expect(
        product!.nutriments,
        const Nutriments(kcal: 250, protein: 12.5, fat: 7.25),
      );
    });

    test('derives kcal from kJ when kcal is missing', () {
      final n = parseOffNutriments({'energy_100g': 418.4});
      expect(n.kcal, closeTo(100, 1e-9));

      final n2 = parseOffNutriments({'energy-kj_100g': 836.8});
      expect(n2.kcal, closeTo(200, 1e-9));
    });

    test('prefers explicit kcal over kJ', () {
      final n = parseOffNutriments({
        'energy-kcal_100g': 50,
        'energy_100g': 9999,
      });
      expect(n.kcal, 50);
    });

    test('drops negative values', () {
      final n = parseOffNutriments({'fat_100g': -1, 'proteins_100g': 2});
      expect(n.fat, isNull);
      expect(n.protein, 2);
    });

    test('status 0 means not found', () {
      expect(
        parseOffProductResponse({
          'status': 0,
          'status_verbose': 'product not found',
        }, barcode: '1'),
        isNull,
      );
    });

    test('missing product object means not found', () {
      expect(parseOffProductResponse({'status': 1}, barcode: '1'), isNull);
    });
  });

  group('unit and quantities', () {
    test('drink with ml package is measured in ml', () {
      final product = parseOffProductResponse({
        'status': 1,
        'product': {
          'nutrition_data_per': '100g',
          'product_quantity': 330,
          'product_quantity_unit': 'ml',
          'serving_quantity': '330',
          'serving_quantity_unit': 'ml',
        },
      }, barcode: '5449000000996');

      expect(product!.unit, NutritionUnit.milliliters);
      expect(product.packageQuantity, 330);
      expect(product.servingQuantity, 330);
    });

    test('beverage category without quantity is ml', () {
      expect(
        detectOffUnit({
          'categories_tags': ['en:beverages', 'en:energy-drinks'],
        }),
        NutritionUnit.milliliters,
      );
    });

    test('solid food defaults to grams, invalid quantities are null', () {
      final product = parseOffProductResponse({
        'status': 1,
        'product': {
          'product_quantity': 0,
          'product_quantity_unit': 'g',
          'serving_quantity': 'abc',
          'categories_tags': ['en:snacks'],
        },
      }, barcode: '1');

      expect(product!.unit, NutritionUnit.grams);
      expect(product.packageQuantity, isNull);
      expect(product.servingQuantity, isNull);
    });
  });

  group('stores', () {
    Product? parse(Map<String, dynamic> product) => parseOffProductResponse({
      'status': 1,
      'product': product,
    }, barcode: '1');

    test('come from stores_tags and private-label brands', () {
      expect(
        parse({
          'brands': 'Pilos, Lidl',
          'stores_tags': ['biedronka', 'lidl-polska', 'tesco'],
        })!.stores,
        ['biedronka', 'lidl'],
      );
      expect(parse({'brands': 'Szamamm'})!.stores, ['zabka']);
    });

    test('are empty when unknown or missing', () {
      expect(parse({'brands': 'Mlekovita'})!.stores, isEmpty);
      expect(parse({'stores_tags': 'lidl'})!.stores, isEmpty);
      expect(parse({})!.stores, isEmpty);
    });
  });
}
