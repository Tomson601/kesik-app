import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/features/recipes/domain/recipe.dart';

void main() {
  const beef = RecipeItem(
    barcode: '1',
    name: 'Wołowina',
    amount: 500,
    per100: Nutriments(kcal: 200, protein: 20, fat: 13, carbs: 0),
  );
  const onion = RecipeItem(
    name: 'Cebula',
    amount: 200,
    per100: Nutriments(kcal: 40, protein: 1, fat: 0, carbs: 9),
  );
  const stock = RecipeItem(
    name: 'Bulion',
    amount: 300,
    unit: NutritionUnit.milliliters,
    per100: Nutriments(kcal: 5, protein: 0.5, fat: 0.2, carbs: 0.3),
  );

  const goulash = Recipe(id: 'r1', name: 'Gulasz', items: [beef, onion, stock]);

  test('sums ingredients and divides by their weight by default', () {
    // kcal: 1000 + 80 + 15 = 1095 over 1000 g.
    expect(goulash.rawWeight, 1000);
    expect(goulash.finalWeight, 1000);
    expect(goulash.total.kcal.value, closeTo(1095, 1e-9));
    expect(goulash.per100.kcal, closeTo(109.5, 1e-9));
    expect(goulash.per100.protein, closeTo(10.35, 1e-9));
  });

  test('cooked weight concentrates values; servings split the dish', () {
    final cooked = goulash.copyWith(cookedWeight: 730, servings: 4);
    expect(cooked.per100.kcal, closeTo(1095 * 100 / 730, 1e-9));
    expect(cooked.servingWeight, 182.5);
    // Clearing goes back to the raw weight.
    final cleared = cooked.copyWith(
      clearCookedWeight: true,
      clearServings: true,
    );
    expect(cleared.finalWeight, 1000);
    expect(cleared.servingWeight, isNull);
  });

  test('missing values make the sum partial, never zero', () {
    const salt = RecipeItem(name: 'Sól', amount: 5);
    final recipe = goulash.copyWith(items: [beef, salt]);
    expect(recipe.isPartial, isTrue);
    expect(recipe.per100.kcal, closeTo(1000 * 100 / 505, 1e-9));

    const unknown = Recipe(id: 'r2', name: 'X', items: [salt]);
    expect(unknown.per100.kcal, isNull);
    expect(const Recipe(id: 'r3', name: 'Pusty').per100, Nutriments.empty);
  });

  test('toProduct builds the searchable product row', () {
    final product = goulash.copyWith(servings: 4).toProduct();
    expect(product.barcode, 'r1');
    expect(product.source, ProductSource.recipe);
    expect(product.isRecipe, isTrue);
    expect(product.unit, NutritionUnit.grams);
    expect(product.servingQuantity, 250);
    expect(product.packageQuantity, 1000);
    expect(product.ingredients, 'Wołowina 500 g, Cebula 200 g, Bulion 300 ml');
    expect(product.nutriments.kcal, closeTo(109.5, 1e-9));
  });

  test('item from product copies values; JSON round trip', () {
    const product = Product(
      barcode: '590',
      name: 'Ryż',
      nutriments: Nutriments(kcal: 350),
    );
    final item = RecipeItem.fromProduct(product, 80);
    expect(item.portion.kcal, 280);

    final recipe = goulash.copyWith(items: [item, stock], cookedWeight: 900);
    expect(Recipe.fromJson(recipe.toJson()), recipe);
  });
}
