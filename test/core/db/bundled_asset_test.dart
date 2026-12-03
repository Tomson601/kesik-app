import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/bundled_products_db.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/features/search/data/bundled_product_source.dart';
import 'package:kesik/features/search/domain/search_text.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Checks the real assets/db/products_pl.db shipped with the app.
void main() {
  late Database db;

  setUpAll(() async {
    sqfliteFfiInit();
    // Tests run from the project root.
    db = await databaseFactoryFfiNoIsolate.openDatabase(
      p.absolute(bundledDbAsset),
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
  });

  tearDownAll(() => db.close());

  test('dataset version matches bundledDbVersion', () async {
    final rows = await db.query(
      'meta',
      where: 'key = ?',
      whereArgs: ['version'],
    );
    expect(int.parse(rows.single['value']! as String), bundledDbVersion);
  });

  test('contains a sensible number of products with energy', () async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM products WHERE kcal IS NOT NULL',
    );
    expect(rows.single['n'], greaterThan(10000));
  });

  test('search on real data finds Polish names without diacritics', () async {
    final results = await BundledProductSource(db)
        .search(searchTokens('maslo ekstra'));
    expect(results, isNotEmpty);
    expect(
      normalizeForSearch(results.first.name!),
      allOf(contains('maslo'), contains('ekstra')),
    );
  });

  test('drinks are measured in ml', () async {
    final dzik = await BundledProductSource(db).find('5904988313358');
    expect(dzik?.unit, NutritionUnit.milliliters);
  });

  test('inflected queries find base forms (PoliMorf)', () async {
    final source = BundledProductSource(db);
    final results = await source.search(searchTokens('jabłek'));
    expect(
      results.map((p) => normalizeForSearch(p.name!)),
      anyElement(contains('jablk')),
    );
    final lemmas = await source.lemmasFor(['maslem']);
    expect(lemmas['maslem'], contains('maslo'));
  });

  test('many products have ingredients and image URLs', () async {
    final rows = await db.rawQuery(
      'SELECT COUNT(ingredients) AS ing, COUNT(image_url) AS img '
      'FROM products',
    );
    expect(rows.single['ing'], greaterThan(5000));
    expect(rows.single['img'], greaterThan(10000));
  });
}
