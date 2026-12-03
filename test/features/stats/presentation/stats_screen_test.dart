import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/diary/data/diary_repository.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';
import 'package:kesik/features/profile/presentation/profile_providers.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:kesik/features/stats/data/weight_repository.dart';
import 'package:kesik/features/stats/domain/weight_entry.dart';
import 'package:kesik/features/stats/presentation/stats_providers.dart';
import 'package:kesik/features/stats/presentation/stats_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/fake_profile_repository.dart';
import '../../../helpers/test_database.dart';

void main() {
  late Database db;

  setUpAll(() => initializeDateFormatting('pl_PL'));
  setUp(() async {
    db = await openTestDatabase();
    final diary = DiaryRepository(db);
    // 3 logged days: 1900, 2050 and 2600 kcal.
    for (final (date, kcal) in [
      ('2026-12-01', 1900.0),
      ('2026-12-02', 2050.0),
      ('2026-12-03', 2600.0),
    ]) {
      await diary.add(
        DiaryEntry(
          productName: 'Owsianka',
          amount: 100,
          mealType: MealType.breakfast,
          date: date,
          createdAt: DateTime.parse(date),
          per100: Nutriments(kcal: kcal, protein: 100, fat: 40, carbs: 200),
        ),
      );
    }
    final weights = WeightRepository(db);
    await weights.save(const WeightEntry(date: '2026-11-28', kg: 81));
    await weights.save(const WeightEntry(date: '2026-12-03', kg: 80.2));
  });
  tearDown(() => db.close());

  testWidgets('shows averages, target days, streak, top and weight', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          bundledProductSourceProvider.overrideWith((ref) async => null),
          statsTodayProvider.overrideWithValue(DateTime(2026, 12, 3)),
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
        child: MaterialApp(theme: AppTheme.light(), home: const StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2183 kcal'), findsOneWidget, reason: '6550 / 3');
    expect(find.text('Cel: 2000 kcal'), findsOneWidget);
    expect(
      find.text('W normie (±10% celu): 2 z 3 dni z wpisami'),
      findsOneWidget,
    );
    expect(find.text('3 dni'), findsOneWidget, reason: 'streak');
    expect(find.text('3 z 7'), findsOneWidget);
    expect(find.text('3× · 6550 kcal'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Zapisz wagę'), 200);
    expect(find.text('Ostatni pomiar: 80,2 kg (3 grudnia)'), findsOneWidget);
    expect(find.text('−0,8 kg w 5 dni'), findsOneWidget);

    // Longer range re-queries without errors.
    await tester.scrollUntilVisible(find.text('30 dni'), -200);
    await tester.tap(find.text('30 dni'));
    await tester.pumpAndSettle();
    expect(find.text('3 z 30'), findsOneWidget);
  });
}
