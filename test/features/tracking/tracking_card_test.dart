import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/reminders/domain/reminder_settings.dart';
import 'package:kesik/features/settings/data/settings_repository.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';
import 'package:kesik/features/tracking/data/tracking_repository.dart';
import 'package:kesik/features/tracking/domain/tracking.dart';
import 'package:kesik/features/tracking/presentation/tracking_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: TrackingCard(date: '2026-12-21'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('adds and undoes glasses of water', (tester) async {
    await pump(tester);
    expect(find.text('0 z 2 l'), findsOneWidget);
    // No creatine chip unless its reminder is on.
    expect(find.text('Kreatyna'), findsNothing);

    await tester.tap(find.text('250 ml'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('250 ml'));
    await tester.pumpAndSettle();
    expect(find.text('500 z 2 l'), findsOneWidget);

    await tester.tap(find.byTooltip('Cofnij ostatnią szklankę'));
    await tester.pumpAndSettle();
    expect(find.text('250 z 2 l'), findsOneWidget);
  });

  testWidgets('creatine can be ticked off when its reminder is on', (
    tester,
  ) async {
    await tester.runAsync(
      () => SettingsRepository(db).save(
        AppSettings.defaults.copyWith(
          reminders: const ReminderSettings(creatine: true),
          hydration: const HydrationSettings(goalMl: 2500, glassMl: 330),
        ),
      ),
    );
    await pump(tester);
    expect(find.text('0 z 2,5 l'), findsOneWidget);
    await tester.tap(find.text('Kreatyna'));
    await tester.pumpAndSettle();
    final day = await tester.runAsync(
      () => TrackingRepository(db).forDate('2026-12-21'),
    );
    expect(day!.took(Supplement.creatine), isTrue);
    expect(find.text('330 ml'), findsOneWidget);
  });
}
