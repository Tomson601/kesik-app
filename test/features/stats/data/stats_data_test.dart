import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/data/diary_repository.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/stats/data/weight_repository.dart';
import 'package:kesik/features/stats/domain/weight_entry.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('diary entries between dates and logged days', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = DiaryRepository(db);
    for (final date in [
      '2026-11-30',
      '2026-12-01',
      '2026-12-01',
      '2026-12-03',
    ]) {
      await repo.add(
        DiaryEntry(
          productName: 'X',
          amount: 100,
          mealType: MealType.lunch,
          date: date,
          createdAt: DateTime(2026),
          per100: const Nutriments(kcal: 100),
        ),
      );
    }
    final between = await repo.entriesBetween('2026-12-01', '2026-12-03');
    expect(between.map((e) => e.date), [
      '2026-12-01',
      '2026-12-01',
      '2026-12-03',
    ]);
    expect(await repo.loggedDates(), [
      '2026-12-03',
      '2026-12-01',
      '2026-11-30',
    ]);
  });

  test('weight: one per day, ranges and latest', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = WeightRepository(db);
    expect(await repo.latest(), isNull);

    await repo.save(const WeightEntry(date: '2026-11-20', kg: 82));
    await repo.save(const WeightEntry(date: '2026-12-01', kg: 81));
    await repo.save(const WeightEntry(date: '2026-12-01', kg: 80.6));

    expect(await repo.between('2026-11-25', '2026-12-03'), const [
      WeightEntry(date: '2026-12-01', kg: 80.6),
    ]);
    expect((await repo.latest())!.kg, 80.6);

    await repo.delete('2026-12-01');
    expect((await repo.latest())!.date, '2026-11-20');
  });
}
