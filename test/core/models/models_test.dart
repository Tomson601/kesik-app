import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/json_utils.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';

void main() {
  group('parseNullableDouble', () {
    test('handles numbers, numeric strings and garbage', () {
      expect(parseNullableDouble(12), 12.0);
      expect(parseNullableDouble(12.5), 12.5);
      expect(parseNullableDouble('12.5'), 12.5);
      expect(parseNullableDouble('12,5'), 12.5);
      expect(parseNullableDouble(' 7 '), 7.0);
      expect(parseNullableDouble(''), isNull);
      expect(parseNullableDouble('abc'), isNull);
      expect(parseNullableDouble(null), isNull);
      expect(parseNullableDouble(double.nan), isNull);
      expect(parseNullableDouble(<String>[]), isNull);
    });
  });

  group('Product', () {
    const product = Product(
      barcode: '5900000000001',
      name: 'Jogurt naturalny',
      brand: 'Mleczarnia',
      nutriments: Nutriments(kcal: 61, protein: 4.3, fat: 3, carbs: 4.6),
      unit: NutritionUnit.milliliters,
      packageQuantity: 400,
      servingQuantity: 150,
      stores: ['zabka', 'lidl'],
    );

    test('toJson/fromJson round trip', () {
      expect(Product.fromJson(product.toJson()), product);
      expect(Product.fromJson({'barcode': '1'}).stores, isEmpty);
      expect(product == product.copyWith(stores: ['lidl']), isFalse);
    });

    test('fromJson keeps missing macros as null', () {
      final p = Product.fromJson({
        'barcode': '1',
        'nutriments': {'kcal': 100},
      });
      expect(p.nutriments.kcal, 100);
      expect(p.nutriments.protein, isNull);
      expect(p.name, isNull);
    });

    test('source survives JSON and defaults to Open Food Facts', () {
      final own = product.copyWith(source: ProductSource.user);
      expect(Product.fromJson(own.toJson()).source, ProductSource.user);
      expect(Product.fromJson({'barcode': '1'}).source, ProductSource.off);
      expect(own.isUserProduct, isTrue);
      expect(own == product, isFalse);
    });

    test('generated ids are not barcodes', () {
      final id = newUserProductId(DateTime(2026, 12, 3));
      expect(id, startsWith('u'));
      expect(isRealBarcode(id), isFalse);
      expect(isRealBarcode('5900000000001'), isTrue);
    });

    test('copyWith replaces only given fields', () {
      final copy = product.copyWith(name: 'Kefir');
      expect(copy.name, 'Kefir');
      expect(copy.barcode, product.barcode);
      expect(copy.nutriments, product.nutriments);
    });
  });
}
