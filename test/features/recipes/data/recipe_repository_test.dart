import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/recipes/data/recipe_repository.dart';
import 'package:kesik/features/recipes/domain/recipe.dart';

import '../../../helpers/test_database.dart';

void main() {
  const pasta = RecipeItem(
    barcode: '1',
    name: 'Makaron',
    amount: 200,
    per100: Nutriments(kcal: 350, carbs: 70),
  );
  const sauce = RecipeItem(
    name: 'Sos',
    amount: 300,
    per100: Nutriments(kcal: 60),
  );
  const recipe = Recipe(
    id: 'r1',
    name: 'Spaghetti',
    items: [pasta, sauce],
    cookedWeight: 800,
    servings: 2,
  );

  test('saves, finds and lists recipes with ordered items', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = RecipeRepository(db);

    await repo.save(recipe);
    await repo.save(const Recipe(id: 'r2', name: 'Bigos', items: [sauce]));

    expect(await repo.find('r1'), recipe);
    expect((await repo.all()).map((r) => r.name), ['Bigos', 'Spaghetti']);
    expect(await repo.find('nope'), isNull);
  });

  test('mirrors the recipe as a product and updates it on edit', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = RecipeRepository(db);
    final products = SqfliteProductLocalSource(db);

    await repo.save(recipe);
    Product? row = await products.find('r1');
    expect(row!.source, ProductSource.recipe);
    expect(row.nutriments.kcal, closeTo((700 + 180) * 100 / 800, 1e-9));
    expect(row.servingQuantity, 400);

    // Editing replaces items (no leftovers) and the product values.
    await repo.save(recipe.copyWith(items: [pasta], clearCookedWeight: true));
    expect((await repo.find('r1'))!.items, [pasta]);
    row = await products.find('r1');
    expect(row!.nutriments.kcal, 350);

    // API data never replaces a recipe row.
    await products.save(const Product(barcode: 'r1', name: 'OFF'));
    expect((await products.find('r1'))!.name, 'Spaghetti');
  });

  test('delete removes the recipe, its items and its product', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = RecipeRepository(db);

    await repo.save(recipe);
    await repo.delete('r1');
    expect(await repo.find('r1'), isNull);
    expect(await db.query('recipe_items'), isEmpty);
    expect(await SqfliteProductLocalSource(db).find('r1'), isNull);
  });
}
