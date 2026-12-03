import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/data/diary_repository.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('adds, lists by date and deletes entries', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = DiaryRepository(db);

    final breakfast = await repo.add(
      DiaryEntry(
        barcode: '590',
        productName: 'Jogurt',
        amount: 150,
        mealType: MealType.breakfast,
        date: '2026-12-03',
        createdAt: DateTime(2026, 12, 3, 8),
        per100: const Nutriments(kcal: 61, protein: 4.3),
      ),
    );
    await repo.add(
      DiaryEntry(
        productName: 'Jabłko',
        amount: 180,
        mealType: MealType.snack,
        date: '2026-12-02',
        createdAt: DateTime(2026, 12, 2, 15),
      ),
    );

    expect(breakfast.id, isNotNull);
    final today = await repo.entriesForDate('2026-12-03');
    expect(today, [breakfast]);
    expect(today.single.per100.fat, isNull);

    await repo.delete(breakfast.id!);
    expect(await repo.entriesForDate('2026-12-03'), isEmpty);
    expect(await repo.entriesForDate('2026-12-02'), hasLength(1));
  });
}
