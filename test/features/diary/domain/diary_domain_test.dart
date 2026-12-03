import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_date.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';

void main() {
  test('diaryDateKey pads month and day', () {
    expect(diaryDateKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
  });

  test('defaultMealTypeFor picks meal by hour', () {
    MealType at(int h) => defaultMealTypeFor(DateTime(2026, 1, 1, h));
    expect(at(7), MealType.breakfast);
    expect(at(13), MealType.lunch);
    expect(at(19), MealType.dinner);
    expect(at(23), MealType.snack);
    expect(at(2), MealType.snack);
  });

  test('MealType db value round trip, unknown falls back to snack', () {
    for (final t in MealType.values) {
      expect(MealType.fromDbValue(t.dbValue), t);
    }
    expect(MealType.fromDbValue('brunch'), MealType.snack);
  });

  test('DiaryEntry json round trip and portion', () {
    final e = DiaryEntry(
      id: 3,
      barcode: '590',
      productName: 'Owsianka',
      amount: 60,
      mealType: MealType.breakfast,
      date: '2026-12-03',
      createdAt: DateTime(2026, 12, 3, 8),
      per100: const Nutriments(kcal: 370, protein: 13),
    );
    expect(DiaryEntry.fromJson(e.toJson()), e);
    expect(e.portion.kcal, closeTo(222, 1e-9));
    expect(e.portion.fat, isNull);
  });
}
