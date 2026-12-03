import '../../../core/models/product.dart';
import '../../catalog/domain/generic_food.dart';
import 'meal_plan_generator.dart';

/// Generic foods that do not work as a planned meal on their own.
const _notPlanned = {'frytki', 'kapusta-kiszona', 'ogorek-kiszony'};

/// The planner's food pool: catalog foods by category, plus the user's own
/// dishes ([recipes]) as preferred main dishes. Fast food and small extras
/// (butter, sauces, sweets) are left out.
List<PlanFood> planFoods(
  Iterable<GenericFood> catalog, {
  Iterable<Product> recipes = const [],
}) {
  PlanRole? roleOf(GenericFood f) {
    if (_notPlanned.contains(f.id)) return null;
    final serving = f.serving ?? 0;
    return switch (f.category) {
      FoodCategory.breakfast => PlanRole.breakfast,
      FoodCategory.soups => PlanRole.soup,
      FoodCategory.mains => PlanRole.main,
      FoodCategory.sides => PlanRole.side,
      FoodCategory.salads => PlanRole.salad,
      FoodCategory.baked => PlanRole.bread,
      FoodCategory.fruit => PlanRole.fruit,
      FoodCategory.desserts => PlanRole.dessert,
      FoodCategory.vegetables when serving >= 80 => PlanRole.vegetable,
      FoodCategory.dairy when serving >= 100 => PlanRole.dairy,
      _ => null,
    };
  }

  return [
    for (final f in catalog)
      if (roleOf(f) case final role?)
        PlanFood(product: f.toProduct(), role: role, serving: f.serving ?? 100),
    for (final r in recipes)
      if ((r.nutriments.kcal ?? 0) > 0)
        PlanFood(
          product: r,
          role: PlanRole.main,
          serving: r.servingQuantity ?? 300,
          preferred: true,
        ),
  ];
}
