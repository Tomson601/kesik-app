import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/search/data/bundled_product_source.dart';
import 'package:kesik/features/search/data/product_search_repository.dart';

import '../../../helpers/bundled_db.dart';
import '../../../helpers/test_database.dart';

void main() {
  late BundledProductSource bundled;

  setUp(() async {
    final db = await openTestBundledDb([
      {
        'barcode': '1',
        'name': 'Masło ekstra',
        'brand': 'Mlekovita',
        'kcal': 748,
        'popularity': 50,
      },
      {
        'barcode': '2',
        'name': 'Masło orzechowe',
        'brand': 'Sante',
        'kcal': 620,
        'popularity': 90,
      },
      {
        'barcode': '3',
        'name': 'Woda mineralna',
        'brand': 'Żywiec Zdrój',
        'kcal': 0,
        'unit': 'ml',
        'package_quantity': 1500,
        'popularity': 99,
      },
      {
        'barcode': '4',
        'name': 'Ciasto z masłem',
        'kcal': 420,
        'popularity': 100,
      },
    ]);
    addTearDown(db.close);
    bundled = BundledProductSource(db);
  });

  test('find by barcode maps all fields', () async {
    final p = (await bundled.find('3'))!;
    expect(p.name, 'Woda mineralna');
    expect(p.brand, 'Żywiec Zdrój');
    expect(p.unit, NutritionUnit.milliliters);
    expect(p.packageQuantity, 1500);
    expect(p.nutriments.kcal, 0);
    expect(await bundled.find('999'), isNull);
  });

  test('search ignores diacritics and case, every token must match', () async {
    final names = (await bundled.search(['maslo'])).map((p) => p.name);
    // Names starting with the token first, then by popularity. No stemming:
    // "masłem" does not match "maslo".
    expect(names, ['Masło orzechowe', 'Masło ekstra']);

    final infix = await bundled.search(['masl']);
    expect(infix.map((p) => p.barcode), ['2', '1', '4']);

    final narrowed = await bundled.search(['maslo', 'ekstra']);
    expect(narrowed.single.barcode, '1');

    final byBrand = await bundled.search(['zywiec']);
    expect(byBrand.single.barcode, '3');
  });

  test('repository puts cached products first without duplicates', () async {
    final cacheDb = await openTestDatabase();
    addTearDown(cacheDb.close);
    final cache = SqfliteProductLocalSource(cacheDb);
    await cache.save(
      const Product(barcode: '1', name: 'Masło ekstra', brand: 'Mlekovita'),
    );

    final repo = ProductSearchRepository(cacheDb: cacheDb, bundled: bundled);
    final results = await repo.search('Masło');
    expect(results.map((p) => p.barcode), ['1', '2']);
    expect(await repo.search('   '), isEmpty);
    expect((await repo.recent()).single.barcode, '1');
  });

  test('works without a bundled database', () async {
    final cacheDb = await openTestDatabase();
    addTearDown(cacheDb.close);
    final repo = ProductSearchRepository(cacheDb: cacheDb);
    expect(await repo.search('maslo'), isEmpty);
  });
}
