import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/product/data/product_local_source.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('saves and finds products, keeping null macros', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final source = SqfliteProductLocalSource(db);

    const product = Product(
      barcode: '590',
      name: 'Chleb',
      nutriments: Nutriments(kcal: 240, carbs: 48),
      unit: NutritionUnit.milliliters,
      packageQuantity: 500,
    );
    expect(await source.find('590'), isNull);

    await source.save(product);
    expect(await source.find('590'), product);

    await source.save(product.copyWith(name: 'Chleb żytni'));
    expect((await source.find('590'))!.name, 'Chleb żytni');
  });

  test('API data never replaces a user product', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final source = SqfliteProductLocalSource(db);

    const own = Product(
      barcode: '590',
      name: 'Mój chleb',
      source: ProductSource.user,
    );
    await source.save(own);
    await source.save(const Product(barcode: '590', name: 'Chleb z OFF'));
    expect(await source.find('590'), own);

    // The user may still update their own product.
    await source.save(own.copyWith(name: 'Mój chleb żytni'));
    expect((await source.find('590'))!.name, 'Mój chleb żytni');
  });

  test('lists and deletes user products only', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final source = SqfliteProductLocalSource(db);

    await source.save(const Product(barcode: '1', name: 'Z sieci'));
    await source.save(
      const Product(barcode: 'u2', name: 'żurek', source: ProductSource.user),
    );
    await source.save(
      const Product(barcode: 'u3', name: 'Bigos', source: ProductSource.user),
    );
    expect((await source.userProducts()).map((p) => p.barcode), ['u3', 'u2']);

    await source.delete('u3');
    expect((await source.userProducts()).single.barcode, 'u2');
    expect(await source.find('1'), isNotNull);
  });

  test('keeps store ids', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final source = SqfliteProductLocalSource(db);
    await source.save(
      const Product(barcode: '7', name: 'Hot dog', stores: ['zabka', 'orlen']),
    );
    expect((await source.find('7'))!.stores, ['zabka', 'orlen']);
    await source.save(const Product(barcode: '8', name: 'Bez sklepu'));
    expect((await source.find('8'))!.stores, isEmpty);
  });
}
