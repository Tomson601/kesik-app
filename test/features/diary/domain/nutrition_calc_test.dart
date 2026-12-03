import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/diary/domain/nutrition_calc.dart';

DiaryEntry entry(double amount, Nutriments per100) => DiaryEntry(
  productName: 'x',
  amount: amount,
  mealType: MealType.lunch,
  date: '2026-12-03',
  createdAt: DateTime(2026, 12, 3),
  per100: per100,
);

void main() {
  group('scaleTo', () {
    test('scales per-100 g value to portion', () {
      expect(scaleTo(200, 50), 100);
      expect(scaleTo(61, 150), closeTo(91.5, 1e-9));
      expect(scaleTo(10, 0), 0);
    });

    test('keeps unknown as null', () {
      expect(scaleTo(null, 100), isNull);
    });
  });

  test('scalePortion scales every nutrient', () {
    expect(
      scalePortion(const Nutriments(kcal: 100, protein: 10, fat: 2), 250),
      const Nutriments(kcal: 250, protein: 25, fat: 5),
    );
  });

  group('MacroTotal.sum', () {
    test('empty list is a real zero', () {
      expect(MacroTotal.sum([]), const MacroTotal(0));
    });

    test('all unknown is null', () {
      expect(MacroTotal.sum([null, null]), const MacroTotal(null));
    });

    test('mixed known/unknown is a partial sum', () {
      expect(
        MacroTotal.sum([10, null, 5]),
        const MacroTotal(15, isPartial: true),
      );
    });

    test('all known is complete', () {
      expect(MacroTotal.sum([1, 2]), const MacroTotal(3));
    });
  });

  test('NutritionSummary sums portions of all entries', () {
    final summary = NutritionSummary.of([
      entry(200, const Nutriments(kcal: 50, protein: 3, fat: 1, carbs: 5)),
      entry(50, const Nutriments(kcal: 400, protein: 10)),
    ]);
    expect(summary.kcal, const MacroTotal(300));
    expect(summary.protein, const MacroTotal(11));
    expect(summary.fat, const MacroTotal(2, isPartial: true));
    expect(summary.carbs, const MacroTotal(10, isPartial: true));
    expect(summary.isPartial, isTrue);
  });
}
