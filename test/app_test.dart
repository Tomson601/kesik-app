import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kesik/app.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/diary/presentation/diary_providers.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';
import 'package:kesik/features/profile/presentation/profile_providers.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';
import 'package:kesik/features/settings/presentation/settings_providers.dart';

import 'helpers/fake_profile_repository.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pl_PL'));

  testWidgets('diary shows today with day summary and meals', (tester) async {
    final entries = [
      DiaryEntry(
        id: 1,
        productName: 'Jogurt naturalny',
        amount: 200,
        mealType: MealType.breakfast,
        date: '2026-12-03',
        createdAt: DateTime(2026, 12, 3, 8),
        per100: const Nutriments(kcal: 61, protein: 4.3, fat: 3, carbs: 4.6),
      ),
    ];

    // Typical phone size (catches layout overflows).
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          diaryEntriesProvider.overrideWith((ref) async => entries),
          bundledProductSourceProvider.overrideWith((ref) async => null),
          profileRepositoryProvider.overrideWith(
            (ref) async => FakeProfileRepository(
              const UserProfile(
                goal: GoalType.lose,
                goals: DailyGoals(
                  kcal: 2000,
                  protein: 120,
                  fat: 60,
                  carbs: 240,
                ),
              ),
            ),
          ),
        ],
        child: const KesikApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dziś'), findsOneWidget);
    expect(find.text('Jogurt naturalny'), findsOneWidget);
    expect(find.text('122 kcal'), findsWidgets);
    expect(find.text('Śniadanie'), findsOneWidget);
    expect(find.text('Nic nie dodano'), findsNWidgets(3));
    expect(find.text('122 kcal · 1 produkt'), findsOneWidget);
    expect(find.text('Skanuj'), findsOneWidget);
    // Goal: 2000 - 122 = 1878 kcal left, macro bars against targets.
    expect(find.text('1878'), findsOneWidget);
    expect(find.text('kcal zostało'), findsOneWidget);
    expect(find.text('9 / 120 g'), findsOneWidget);
  });

  testWidgets('first run shows the onboarding', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          diaryEntriesProvider.overrideWith((ref) async => <DiaryEntry>[]),
          bundledProductSourceProvider.overrideWith((ref) async => null),
          profileRepositoryProvider.overrideWith(
            (ref) async => FakeProfileRepository(),
          ),
        ],
        child: const KesikApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Witaj w Kęsiku'), findsOneWidget);
  });

  testWidgets('hidden meals disappear unless they have entries', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          diaryEntriesProvider.overrideWith(
            (ref) async => [
              DiaryEntry(
                id: 1,
                productName: 'Jabłko',
                amount: 150,
                mealType: MealType.snack,
                date: '2026-12-03',
                createdAt: DateTime(2026, 12, 3, 15),
                per100: const Nutriments(kcal: 52),
              ),
            ],
          ),
          bundledProductSourceProvider.overrideWith((ref) async => null),
          profileRepositoryProvider.overrideWith(
            (ref) async =>
                FakeProfileRepository(const UserProfile(goal: GoalType.none)),
          ),
          currentSettingsProvider.overrideWithValue(
            AppSettings(hiddenMeals: {MealType.dinner, MealType.snack}),
          ),
        ],
        child: const KesikApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Śniadanie'), findsOneWidget);
    expect(find.text('Obiad'), findsOneWidget);
    expect(find.text('Kolacja'), findsNothing);
    expect(find.text('Przekąska'), findsOneWidget, reason: 'has an entry');
  });
}
