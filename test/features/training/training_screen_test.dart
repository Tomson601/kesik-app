import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/diary/domain/diary_date.dart';
import 'package:kesik/features/training/data/training_repository.dart';
import 'package:kesik/features/training/presentation/training_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  late Database db;
  final today = dateOnly(DateTime.now());

  setUpAll(() => initializeDateFormatting('pl_PL'));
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
          home: const TrainingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('builds a plan and ticks today\'s exercises', (tester) async {
    await pump(tester);
    expect(find.text('Brak planu treningowego'), findsOneWidget);

    await tester.tap(find.text('Ułóż plan'));
    await tester.pumpAndSettle();
    final weekdays = [
      'Poniedziałek',
      'Wtorek',
      'Środa',
      'Czwartek',
      'Piątek',
      'Sobota',
      'Niedziela',
    ];
    await tester.tap(find.text(weekdays[today.weekday - 1]));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Push');
    for (final name in ['Wyciskanie', 'Pompki']) {
      await tester.tap(find.text('Dodaj ćwiczenie'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        name,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Zapisz'),
        ),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Push'), findsOneWidget);
    expect(find.text('0/2'), findsOneWidget);
    await tester.tap(find.text('Wyciskanie'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);

    await tester.tap(find.text('Odhacz wszystko'));
    await tester.pumpAndSettle();
    expect(find.text('Trening zaliczony!'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final checks = await tester.runAsync(
      () => TrainingRepository(db).checkedOn(diaryDateKey(today)),
    );
    expect(checks, hasLength(2));
  });
}
