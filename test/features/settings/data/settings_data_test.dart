import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/recipes/data/recipe_repository.dart';
import 'package:kesik/features/recipes/domain/recipe.dart';
import 'package:kesik/features/settings/data/data_maintenance.dart';
import 'package:kesik/features/settings/data/settings_repository.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('settings load defaults, then what was saved', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = SettingsRepository(db);

    expect(await repo.load(), AppSettings.defaults);
    final settings = AppSettings(
      themeMode: AppThemeMode.dark,
      hiddenMeals: {MealType.snack},
    );
    await repo.save(settings);
    await repo.save(settings); // replacing is fine
    expect(await repo.load(), settings);
  });

  test('clearing the cache keeps user products and recipes', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final products = SqfliteProductLocalSource(db);
    await products.save(const Product(barcode: '1', name: 'Z sieci'));
    await products.save(const Product(barcode: '2', name: 'Z sieci 2'));
    await products.save(
      const Product(barcode: 'u1', name: 'Mój', source: ProductSource.user),
    );
    await RecipeRepository(db).save(const Recipe(id: 'r1', name: 'Zupa'));

    expect(await clearProductCache(db), 2);
    final left = (await db.query('products')).map((r) => r['barcode']);
    expect(left, unorderedEquals(['u1', 'r1']));
  });

  test('delete all clears every table of the schema', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    await SettingsRepository(db)
        .save(const AppSettings(themeMode: AppThemeMode.dark));
    await RecipeRepository(db).save(const Recipe(id: 'r1', name: 'Zupa'));

    // Guard: a new table must be added to userDataTables.
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' "
      "AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata'",
    );
    expect(tables.map((t) => t['name']), unorderedEquals(userDataTables));

    await deleteAllData(db);
    for (final table in userDataTables) {
      expect(await db.query(table), isEmpty, reason: table);
    }
  });
}
