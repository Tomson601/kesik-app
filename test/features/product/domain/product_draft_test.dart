import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/product/domain/product_draft.dart';

void main() {
  test('name and kcal are required, the rest is optional', () {
    expect(const ProductDraft().validate(), {
      ProductField.name: ProductFieldError.required,
      ProductField.kcal: ProductFieldError.required,
    });
    expect(const ProductDraft(name: 'Chleb', kcal: '240').isValid, isTrue);
  });

  test('numbers accept a comma and are range-checked', () {
    final errors = const ProductDraft(
      name: 'X',
      kcal: '950',
      protein: 'abc',
      fat: '-1',
      carbs: '12,5',
      servingQuantity: '20000',
    ).validate();
    expect(errors, {
      ProductField.kcal: ProductFieldError.outOfRange,
      ProductField.protein: ProductFieldError.notANumber,
      ProductField.fat: ProductFieldError.outOfRange,
      ProductField.servingQuantity: ProductFieldError.outOfRange,
    });
  });

  test('barcode is optional but must look like one', () {
    const base = ProductDraft(name: 'X', kcal: '1');
    expect(
      ProductDraft(name: base.name, kcal: base.kcal, barcode: '12').validate(),
      {ProductField.barcode: ProductFieldError.invalidBarcode},
    );
    expect(
      ProductDraft(
        name: base.name,
        kcal: base.kcal,
        barcode: '5900000000001',
      ).isValid,
      isTrue,
    );
  });

  test('macros over 100 g in 100 g are rejected, small rounding allowed', () {
    expect(
      const ProductDraft(
        name: 'X',
        kcal: '500',
        protein: '40',
        fat: '40',
        carbs: '30',
      ).validate(),
      {ProductField.carbs: ProductFieldError.macrosOver100},
    );
    expect(
      const ProductDraft(
        name: 'X',
        kcal: '500',
        protein: '30',
        fat: '30',
        carbs: '41',
      ).isValid,
      isTrue,
    );
    // Not checked for liquids (oil is ~92 g of fat per 100 ml).
    expect(
      const ProductDraft(
        name: 'Olej',
        kcal: '828',
        fat: '92',
        carbs: '10',
        unit: NutritionUnit.milliliters,
      ).isValid,
      isTrue,
    );
  });

  test('toProduct builds a user product; empty macros stay null', () {
    final product = const ProductDraft(
      name: '  Chleb wiejski ',
      brand: ' ',
      barcode: '590 000 000 0001',
      kcal: '240',
      carbs: '48,5',
      servingQuantity: '40',
      packageQuantity: '0',
    ).toProduct();
    expect(product.barcode, '5900000000001');
    expect(product.name, 'Chleb wiejski');
    expect(product.brand, isNull);
    expect(product.nutriments, const Nutriments(kcal: 240, carbs: 48.5));
    expect(product.servingQuantity, 40);
    expect(product.packageQuantity, isNull);
    expect(product.source, ProductSource.user);
  });

  test('without a barcode an id is generated; editing keeps the id', () {
    const draft = ProductDraft(name: 'Bigos', kcal: '150');
    final created = draft.toProduct(now: DateTime(2026, 12, 3));
    expect(created.barcode, startsWith('u'));
    expect(draft.toProduct(id: 'u42').barcode, 'u42');
  });

  test('fromProduct pre-fills text with Polish decimals', () {
    const product = Product(
      barcode: 'u1',
      name: 'Jogurt',
      nutriments: Nutriments(kcal: 61, protein: 4.25),
      unit: NutritionUnit.milliliters,
      servingQuantity: 150,
    );
    final draft = ProductDraft.fromProduct(product);
    expect(draft.barcode, '', reason: 'generated ids are hidden');
    expect(draft.kcal, '61');
    expect(draft.protein, '4,25');
    expect(draft.fat, '');
    expect(draft.servingQuantity, '150');
    expect(draft.unit, NutritionUnit.milliliters);
    expect(draft.toProduct(id: product.barcode).nutriments, product.nutriments);
  });
}
