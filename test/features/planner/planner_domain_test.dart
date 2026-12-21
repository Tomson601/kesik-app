import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/features/catalog/data/generic_food_catalog.dart';
import 'package:kesik/features/catalog/domain/generic_food.dart';
import 'package:kesik/features/diary/domain/diary_date.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/planner/domain/meal_plan_generator.dart';
import 'package:kesik/features/planner/domain/month_grid.dart';
import 'package:kesik/features/planner/domain/plan_foods.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';

void main() {
  final catalog = GenericFoodCatalog.parse(
    File(GenericFoodCatalog.asset).readAsStringSync(),
  );

  group('monthGrid', () {
    test('December 2026: whole Monday-first weeks', () {
      final grid = monthGrid(DateTime(2026, 12, 17));
      // 1 Dec 2026 is a Tuesday, 31 Dec a Thursday.
      expect(grid.first, DateTime(2026, 11, 30));
      expect(grid.last, DateTime(2027, 1, 3));
      expect(grid.length % 7, 0);
      expect(grid.where((d) => d.month == 12), hasLength(31));
      expect(grid.every((d) => d.hour == 0), isTrue);
    });

    test('a month starting on Monday starts on the 1st', () {
      expect(monthGrid(DateTime(2027, 2)).first, DateTime(2027, 2, 1));
      expect(firstOfMonth(DateTime(2027, 2, 20)), DateTime(2027, 2));
    });
  });

  group('planFoods', () {
    test('maps categories to roles and leaves out fast food', () {
      final foods = planFoods(catalog.foods);
      final roles = foods.map((f) => f.role).toSet();
      expect(
        roles,
        containsAll([
          PlanRole.breakfast,
          PlanRole.soup,
          PlanRole.main,
          PlanRole.fruit,
        ]),
      );
      final ids = foods.map((f) => f.product.barcode).toSet();
      expect(ids, isNot(contains('g:frytki')));
      expect(
        catalog
            .browse(FoodCategory.fastFood)
            .any((f) => ids.contains(f.productId)),
        isFalse,
      );
    });

    test('own dishes are preferred mains; ones without kcal are skipped', () {
      const recipe = Product(
        barcode: 'recipe:1',
        name: 'Moje leczo',
        nutriments: Nutriments(kcal: 90, protein: 4, fat: 5, carbs: 7),
        servingQuantity: 350,
      );
      const empty = Product(barcode: 'recipe:2', name: 'Bez danych');
      final foods = planFoods(const [], recipes: const [recipe, empty]);
      expect(foods, hasLength(1));
      expect(foods.single.role, PlanRole.main);
      expect(foods.single.preferred, isTrue);
      expect(foods.single.serving, 350);
    });
  });

  group('MealPlanGenerator', () {
    final days = [for (var d = 0; d < 7; d++) DateTime(2026, 12, 7 + d)];
    MealPlanGenerator generator(int seed, {double kcal = 2000}) =>
        MealPlanGenerator(
          foods: planFoods(catalog.foods),
          goals: DailyGoals(
            kcal: kcal,
            protein: kcal * 0.2 / 4,
            fat: kcal * 0.3 / 9,
            carbs: kcal * 0.5 / 4,
          ),
          meals: MealType.values,
          random: Random(seed),
        );

    test('is deterministic for a seed', () {
      final a = generator(1).plan(days, now: DateTime(2026, 12, 3));
      final b = generator(1).plan(days, now: DateTime(2026, 12, 3));
      expect(
        a.map((e) => '${e.barcode}:${e.amount}'),
        b.map((e) => '${e.barcode}:${e.amount}'),
      );
    });

    for (final kcal in [1400.0, 2000.0, 2600.0, 3200.0]) {
      test('each day is within 15 % of $kcal kcal', () {
        final plan = generator(kcal.toInt(), kcal: kcal).plan(days);
        for (final day in days) {
          final items = plan.where((e) => e.date == diaryDateKey(day));
          expect(items, isNotEmpty);
          expect(
            planTotal(items).kcal,
            closeTo(kcal, kcal * 0.15),
            reason: diaryDateKey(day),
          );
          expect(items.map((e) => e.mealType).toSet(), MealType.values.toSet());
        }
      });
    }

    test('main dishes are not repeated within a week', () {
      final mains = {
        for (final f in planFoods(catalog.foods))
          if (f.role == PlanRole.main) f.product.barcode,
      };
      final plan = generator(7).plan(days);
      final planned = [
        for (final e in plan)
          if (mains.contains(e.barcode)) e.barcode,
      ];
      expect(planned.toSet(), hasLength(planned.length));
    });

    test('amounts are rounded portions and keep per-100 g values', () {
      for (final e in generator(3).plan(days.take(2).toList())) {
        expect(e.amount % 5, 0);
        expect(e.amount, greaterThan(0));
        expect(e.per100.kcal, isNotNull);
        expect(e.barcode, startsWith('g:'));
      }
    });

    test('plans only the given meals', () {
      final plan = MealPlanGenerator(
        foods: planFoods(catalog.foods),
        goals: fallbackGoals,
        meals: const [MealType.lunch],
        random: Random(2),
      ).plan([DateTime(2026, 12, 7)]);
      expect(plan.map((e) => e.mealType).toSet(), {MealType.lunch});
    });

    test('no foods gives an empty plan', () {
      final plan = MealPlanGenerator(
        foods: const [],
        goals: fallbackGoals,
        meals: MealType.values,
      ).plan(days);
      expect(plan, isEmpty);
    });
  });
}
