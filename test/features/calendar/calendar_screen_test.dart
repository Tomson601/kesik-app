import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/calendar/data/calendar_repository.dart';
import 'package:kesik/features/calendar/domain/calendar_event.dart';
import 'package:kesik/features/calendar/presentation/calendar_providers.dart';
import 'package:kesik/features/calendar/presentation/calendar_screen.dart';
import 'package:kesik/features/diary/domain/diary_date.dart';
import 'package:kesik/features/training/data/training_repository.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  late Database db;
  final today = dateOnly(DateTime.now());

  setUpAll(() => initializeDateFormatting('pl_PL'));
  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWith((ref) async => db)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CalendarScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    final calendar = CalendarRepository(db);
    await calendar.save(
      CalendarEvent(
        title: 'Dietetyk',
        date: diaryDateKey(today),
        startMinute: 10 * 60,
        endMinute: 11 * 60,
        color: 1,
      ),
    );
    await calendar.save(
      CalendarEvent(title: 'Urodziny Ani', date: diaryDateKey(today)),
    );
    await TrainingRepository(db).saveDay(
      WorkoutDay(
        weekday: today.weekday,
        name: 'Push',
        exercises: const [Exercise(name: 'Pompki')],
      ),
    );
  });

  testWidgets('month view shows events and the workout', (tester) async {
    await seed(tester);
    await pump(tester);
    expect(find.text('Dietetyk'), findsOneWidget);
    expect(find.text('Urodziny Ani'), findsOneWidget);
    expect(find.text('Push'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each view renders without overflow', (tester) async {
    await seed(tester);
    final container = await pump(tester);
    for (final view in CalendarView.values) {
      container.read(calendarViewProvider.notifier).select(view);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: view.name);
      expect(find.text('Dietetyk'), findsWidgets, reason: view.name);
    }
  });

  testWidgets('tapping a day opens the day view; details show the event', (
    tester,
  ) async {
    await seed(tester);
    final container = await pump(tester);
    await tester.tap(find.text('Dietetyk'));
    await tester.pumpAndSettle();
    expect(container.read(calendarViewProvider), CalendarView.day);

    await tester.tap(find.text('Dietetyk'));
    await tester.pumpAndSettle();
    expect(find.text('Dietetyk'), findsNWidgets(2));
    expect(find.textContaining('10:00 – 11:00'), findsWidgets);
  });

  testWidgets('a new event is saved from the editor', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Nowy wpis'));
    await tester.pumpAndSettle();

    // Saving without a title is refused.
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();
    expect(find.text('Wpisz tytuł.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Siłownia');
    await tester.tap(find.text('Cały dzień'));
    await tester.pumpAndSettle();
    final basil = find.bySemanticsLabel('Bazyliowy');
    await tester.scrollUntilVisible(
      basil,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(basil);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    final saved = await tester.runAsync(() => CalendarRepository(db).all());
    expect(saved!.single.title, 'Siłownia');
    expect(saved.single.allDay, isTrue);
    expect(saved.single.color, 6);
    expect(saved.single.date, diaryDateKey(today));
    expect(find.text('Siłownia'), findsOneWidget);
  });
}
