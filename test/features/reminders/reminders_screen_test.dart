import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/reminders/data/reminder_service.dart';
import 'package:kesik/features/reminders/domain/reminder_schedule.dart';
import 'package:kesik/features/reminders/presentation/reminder_providers.dart';
import 'package:kesik/features/reminders/presentation/reminders_screen.dart';
import 'package:kesik/features/settings/data/settings_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

class _FakeService implements ReminderService {
  _FakeService({required this.grant});

  final bool grant;
  int permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grant;
  }

  @override
  Future<void> schedule(List<Reminder> reminders) async {}

  @override
  Stream<ReminderAction> get actions => const Stream.empty();
}

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester, _FakeService service) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          reminderServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const RemindersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder mealSwitch() =>
      find.widgetWithText(SwitchListTile, 'Przypomnienia o posiłkach');

  testWidgets('turning reminders on asks for permission and saves', (
    tester,
  ) async {
    final service = _FakeService(grant: true);
    await pump(tester, service);

    await tester.tap(mealSwitch());
    await tester.pumpAndSettle();

    expect(service.permissionRequests, 1);
    expect(tester.widget<SwitchListTile>(mealSwitch()).value, isTrue);
    final saved = await tester.runAsync(() => SettingsRepository(db).load());
    expect(saved!.reminders.meals, isTrue);
  });

  testWidgets('without permission the switch stays off', (tester) async {
    final service = _FakeService(grant: false);
    await pump(tester, service);

    await tester.tap(mealSwitch());
    await tester.pumpAndSettle();

    expect(service.permissionRequests, 1);
    expect(tester.widget<SwitchListTile>(mealSwitch()).value, isFalse);
    expect(find.textContaining('Brak zgody na powiadomienia'), findsOneWidget);
    final saved = await tester.runAsync(() => SettingsRepository(db).load());
    expect(saved!.reminders.anyEnabled, isFalse);
  });

  testWidgets('water and creatine reminders can be turned on', (tester) async {
    final service = _FakeService(grant: true);
    await pump(tester, service);

    for (final title in ['Picie wody', 'Kreatyna']) {
      final tile = find.widgetWithText(SwitchListTile, title);
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(
      find.text('Powiadomienia na zegarku'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);

    final saved = await tester.runAsync(() => SettingsRepository(db).load());
    expect(saved!.reminders.water, isTrue);
    expect(saved.reminders.creatine, isTrue);
    expect(service.permissionRequests, 2);
  });
}
