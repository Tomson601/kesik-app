import 'dart:math';

import '../../../core/models/nutriments.dart';
import '../../../core/models/product.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/meal_type.dart';
import '../../diary/domain/nutrition_calc.dart';
import '../../profile/domain/user_profile.dart';

/// What a food can be in a planned meal.
enum PlanRole {
  breakfast,
  soup,
  main,
  side,
  vegetable,
  salad,
  bread,
  fruit,
  dairy,
  dessert,
}

/// A food the planner may use: a product with its role and usual portion.
class PlanFood {
  const PlanFood({
    required this.product,
    required this.role,
    required this.serving,
    this.preferred = false,
  });

  final Product product;
  final PlanRole role;

  /// Usual portion in the product's unit.
  final double serving;

  /// The user's own dish: picked more often.
  final bool preferred;

  double get kcalPer100 => product.nutriments.kcal ?? 0;
}

/// Share of the daily energy per meal (renormalized over planned meals).
const mealEnergyShare = {
  MealType.breakfast: 0.25,
  MealType.lunch: 0.40,
  MealType.dinner: 0.25,
  MealType.snack: 0.10,
};

/// Goals used when the user has none: 2000 kcal, 20 / 30 / 50 % energy
/// from protein / fat / carbs.
const fallbackGoals = DailyGoals(kcal: 2000, protein: 100, fat: 67, carbs: 250);

/// Builds day menus from [foods] that fit [goals] ("Zaplanuj
/// automatycznie"). Offline and deterministic for a given [random].
class MealPlanGenerator {
  MealPlanGenerator({
    required List<PlanFood> foods,
    required this.goals,
    required this.meals,
    Random? random,
    this.attempts = 40,
  }) : _random = random ?? Random(),
       _byRole = {
         for (final role in PlanRole.values)
           role: [
             for (final f in foods)
               if (f.role == role && f.kcalPer100 > 0) f,
           ],
       };

  final DailyGoals goals;

  /// Meals to plan, e.g. the visible ones.
  final List<MealType> meals;

  /// Random day menus tried per day; the closest to [goals] wins.
  final int attempts;

  final Random _random;
  final Map<PlanRole, List<PlanFood>> _byRole;

  /// Plans for each of [days]. Main dishes and soups are not repeated
  /// within the plan while there are others to choose from.
  List<DiaryEntry> plan(List<DateTime> days, {DateTime? now}) {
    final created = now ?? DateTime.now();
    final used = <String>{};
    final result = <DiaryEntry>[];
    for (final day in days) {
      List<_Item>? best;
      var bestScore = double.infinity;
      for (var i = 0; i < attempts; i++) {
        final menu = _day(used);
        final score = _score(menu);
        if (score < bestScore) {
          bestScore = score;
          best = menu;
        }
      }
      for (final item in best ?? const <_Item>[]) {
        if (item.food.role == PlanRole.main ||
            item.food.role == PlanRole.soup) {
          used.add(item.food.product.barcode);
        }
        final product = item.food.product;
        result.add(
          DiaryEntry(
            barcode: product.barcode,
            productName: product.name ?? '',
            amount: item.amount,
            unit: product.unit,
            mealType: item.meal,
            date: diaryDateKey(day),
            createdAt: created,
            per100: product.nutriments,
          ),
        );
      }
    }
    return result;
  }

  List<_Item> _day(Set<String> used) {
    final shares = {for (final m in meals) m: mealEnergyShare[m]!};
    final total = shares.values.fold(0.0, (a, b) => a + b);
    return [
      for (final meal in meals)
        ..._meal(meal, goals.kcal * shares[meal]! / total, used),
    ];
  }

  List<_Item> _meal(MealType meal, double targetKcal, Set<String> used) {
    final foods = <PlanFood>[];
    void add(PlanRole role, {bool avoidUsed = false}) {
      final food = _pick(
        role,
        avoid: {
          if (avoidUsed) ...used,
          for (final f in foods) f.product.barcode,
        },
      );
      if (food != null) foods.add(food);
    }

    switch (meal) {
      case MealType.breakfast:
        add(PlanRole.breakfast);
        if (_chance(0.6)) add(PlanRole.fruit);
      case MealType.lunch:
        if (_chance(0.5)) add(PlanRole.soup, avoidUsed: true);
        add(PlanRole.main, avoidUsed: true);
        final main = foods.isEmpty ? null : foods.last;
        if (main != null && main.role == PlanRole.main && _lowCarb(main)) {
          add(PlanRole.side);
        }
        if (_chance(0.5)) {
          add(_chance(0.5) ? PlanRole.vegetable : PlanRole.salad);
        }
      case MealType.dinner:
        if (_chance(0.5)) {
          add(PlanRole.salad);
          add(PlanRole.bread);
        } else {
          add(PlanRole.breakfast);
          if (_chance(0.5)) add(PlanRole.vegetable);
        }
      case MealType.snack:
        final roll = _random.nextDouble();
        add(
          roll < 0.5
              ? PlanRole.fruit
              : roll < 0.85
              ? PlanRole.dairy
              : PlanRole.dessert,
        );
    }
    if (foods.isEmpty) return const [];

    double baseKcal() =>
        foods.fold(0.0, (sum, f) => sum + f.kcalPer100 * f.serving / 100);

    // Much too small even with bigger portions (high goals): one more
    // food rather than a huge plate.
    if (targetKcal / baseKcal() > 1.4) {
      add(switch (meal) {
        MealType.breakfast => _chance(0.5) ? PlanRole.bread : PlanRole.dairy,
        MealType.lunch => _chance(0.5) ? PlanRole.side : PlanRole.salad,
        MealType.dinner => _chance(0.5) ? PlanRole.bread : PlanRole.fruit,
        MealType.snack => _chance(0.5) ? PlanRole.dairy : PlanRole.fruit,
      });
    }

    // One factor for the whole meal keeps its proportions.
    final factor = (targetKcal / baseKcal()).clamp(0.6, 1.6);
    return [for (final f in foods) _Item(meal, f, _round(f.serving * factor))];
  }

  PlanFood? _pick(PlanRole role, {Set<String> avoid = const {}}) {
    final all = _byRole[role]!;
    if (all.isEmpty) return null;
    final fresh = [
      for (final f in all)
        if (!avoid.contains(f.product.barcode)) f,
    ];
    final pool = fresh.isEmpty ? all : fresh;
    // Own dishes count three times.
    final weighted = [
      for (final f in pool) ...List.filled(f.preferred ? 3 : 1, f),
    ];
    return weighted[_random.nextInt(weighted.length)];
  }

  bool _chance(double p) => _random.nextDouble() < p;

  /// Less than a third of the energy from carbohydrates.
  static bool _lowCarb(PlanFood f) {
    final kcal = f.kcalPer100;
    final carbs = f.product.nutriments.carbs ?? 0;
    return kcal > 0 && carbs * 4 / kcal < 0.33;
  }

  static double _round(double amount) {
    final step = amount < 60 ? 5.0 : 10.0;
    return max(step, (amount / step).round() * step);
  }

  /// Relative distance from the goals; energy counts twice as much as the
  /// three macronutrients together.
  double _score(List<_Item> menu) {
    final total = sumNutriments([
      for (final item in menu)
        scalePortion(item.food.product.nutriments, item.amount),
    ]);
    double off(double? value, double goal) =>
        goal <= 0 ? 0 : ((value ?? 0) - goal).abs() / goal;
    return 2 * off(total.kcal, goals.kcal) +
        (off(total.protein, goals.protein) +
                off(total.fat, goals.fat) +
                off(total.carbs, goals.carbs)) /
            3;
  }
}

class _Item {
  const _Item(this.meal, this.food, this.amount);

  final MealType meal;
  final PlanFood food;
  final double amount;
}

/// Sum of the planned [items] (unknown values count as 0).
Nutriments planTotal(Iterable<DiaryEntry> items) =>
    sumNutriments([for (final i in items) i.portion]);
