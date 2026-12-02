import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/app.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/diary/presentation/diary_providers.dart';

void main() {
  testWidgets('diary shows today with day summary and meals', (tester) async {
    final entries = [
      DiaryEntry(
        id: 1,
        productName: 'Jogurt naturalny',
        grams: 200,
        mealType: MealType.breakfast,
        date: '2026-12-03',
        createdAt: DateTime(2026, 12, 3, 8),
        per100: const Nutriments(kcal: 61, protein: 4.3, fat: 3, carbs: 4.6),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [diaryEntriesProvider.overrideWith((ref) async => entries)],
        child: const KesikApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dziś'), findsOneWidget);
    expect(find.text('Podsumowanie dnia'), findsOneWidget);
    expect(find.text('Jogurt naturalny'), findsOneWidget);
    expect(find.text('122 kcal'), findsWidgets);
    expect(find.text('Śniadanie'), findsOneWidget);
    expect(find.text('Nic nie dodano'), findsNWidgets(3));
    expect(find.text('Skanuj'), findsOneWidget);
  });
}
