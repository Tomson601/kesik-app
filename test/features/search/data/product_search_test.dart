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
    final db = await openTestBundledDb(
      [
        {
          'barcode': '1',
          'name': 'Masło ekstra',
          'brand': 'Mlekovita',
          'kcal': 748,
          'popularity': 50,
          'ingredients': 'śmietanka',
          'image_url': 'https://images.openfoodfacts.org/images/products/1.jpg',
        },
        {
          'barcode': '2',
          'name': 'Masło orzechowe',
          'brand': 'Sante',
          'kcal': 620,
          'popularity': 90,
          'stores': 'biedronka,lidl',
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
          // As produced by the build script: "masłem" -> "maslo".
          'lemmas': 'ciasto z maslo',
        },
        {
          'barcode': '5',
          'name': 'Sok z jabłek',
          'kcal': 45,
          'lemmas': 'sok z jablko',
          'stores': 'lidl',
        },
      ],
      wordForms: {'maslem': 'maslo', 'jablek': 'jablka jablko'},
    );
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

    final butter = (await bundled.find('1'))!;
    expect(butter.ingredients, 'śmietanka');
    expect(butter.imageUrl, endsWith('/1.jpg'));
  });

  test('search ignores diacritics and case, every token must match', () async {
    final narrowed = await bundled.search(['maslo', 'ekstra']);
    expect(narrowed.single.barcode, '1');

    final byBrand = await bundled.search(['zywiec']);
    expect(byBrand.single.barcode, '3');

    // Partial typing matches substrings.
    final partial = await bundled.search(['masl']);
    expect(partial.map((p) => p.barcode), ['2', '1', '4']);
  });

  test('search matches inflected forms via base forms', () async {
    // "maslo" finds "Ciasto z masłem" through its lemma.
    final names = (await bundled.search(['maslo'])).map((p) => p.name);
    expect(names, ['Masło orzechowe', 'Masło ekstra', 'Ciasto z masłem']);

    // An inflected query finds the base form in names.
    final inflected = await bundled.search(['maslem']);
    expect(inflected.map((p) => p.barcode), containsAll(['1', '2', '4']));

    final apples = await bundled.search(['jablko']);
    expect(apples.single.barcode, '5');
  });

  test('store filter narrows results and lists a store without a query', () {
    return Future.wait([
      bundled.find('2').then((p) => expect(p!.stores, ['biedronka', 'lidl'])),
      bundled.find('1').then((p) => expect(p!.stores, isEmpty)),
      bundled
          .search(['maslo'], store: 'lidl')
          .then((r) => expect(r.map((p) => p.barcode), ['2'])),
      bundled
          .search(const [], store: 'lidl')
          .then((r) => expect(r.map((p) => p.barcode), ['2', '5'])),
      bundled.search(const [], store: 'zabka').then((r) => expect(r, isEmpty)),
      bundled.search(const []).then((r) => expect(r, isEmpty)),
    ]);
  });

  test('repository filters cached products by store too', () async {
    final cacheDb = await openTestDatabase();
    addTearDown(cacheDb.close);
    final cache = SqfliteProductLocalSource(cacheDb);
    await cache.save(
      const Product(barcode: '9', name: 'Kanapka', stores: ['zabka']),
    );
    await cache.save(const Product(barcode: '8', name: 'Kanapka domowa'));

    final repo = ProductSearchRepository(cacheDb: cacheDb, bundled: bundled);
    expect(
      (await repo.search('kanapka', store: 'zabka')).map((p) => p.barcode),
      ['9'],
    );
    expect((await repo.search('', store: 'lidl')).map((p) => p.barcode), [
      '2',
      '5',
    ]);
  });

  test('lemmasFor always includes the token itself', () async {
    final lemmas = await bundled.lemmasFor(['jablek', 'woda']);
    expect(lemmas['jablek'], {'jablek', 'jablka', 'jablko'});
    expect(lemmas['woda'], {'woda'});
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
    expect(results.map((p) => p.barcode), ['1', '2', '4']);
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
