import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/export/data/export_files.dart';
import 'package:kesik/features/export/presentation/export_providers.dart';
import 'package:kesik/features/export/presentation/export_screen.dart';
import 'package:kesik/features/stats/data/weight_repository.dart';
import 'package:kesik/features/stats/domain/weight_entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

class _FakeFiles implements ExportFiles {
  final shared = <List<ExportFile>>[];
  String? toPick;

  @override
  Future<bool> share(List<ExportFile> files, {required String subject}) async {
    shared.add(files);
    return true;
  }

  @override
  Future<String?> pickText() async => toPick;
}

void main() {
  late Database db;

  setUpAll(() => initializeDateFormatting('pl_PL'));
  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester, _FakeFiles files) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          exportFilesProvider.overrideWithValue(files),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const ExportScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapAndWait(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    // The database work runs outside the fake clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('exports a backup, CSV files and the calendar', (tester) async {
    final files = _FakeFiles();
    await pump(tester, files);

    await tapAndWait(tester, 'Eksportuj kopię');
    await tapAndWait(tester, 'Eksportuj do CSV');
    await tapAndWait(tester, 'Eksportuj kalendarz (.ics)');

    expect(files.shared, hasLength(3));
    expect(files.shared[0].single.name, endsWith('.json'));
    expect(files.shared[1].map((f) => f.name.split('-')[1]), [
      'dziennik',
      'waga',
      'woda',
      'trening',
    ]);
    expect(files.shared[1].every((f) => f.bom), isTrue);
    expect(files.shared[2].single.content, startsWith('BEGIN:VCALENDAR'));
  });

  testWidgets('restoring a backup asks first and replaces the data', (
    tester,
  ) async {
    final files = _FakeFiles();
    await tester.runAsync(
      () =>
          WeightRepository(db)
              .save(const WeightEntry(date: '2026-12-01', kg: 80)),
    );
    await pump(tester, files);
    await tapAndWait(tester, 'Eksportuj kopię');
    files.toPick = files.shared.single.single.content;

    await tester.runAsync(
      () =>
          WeightRepository(db)
              .save(const WeightEntry(date: '2026-12-02', kg: 79)),
    );
    await tapAndWait(tester, 'Przywróć z kopii');
    expect(find.text('Przywrócić kopię?'), findsOneWidget);
    await tapAndWait(tester, 'Przywróć');

    expect(find.text('Przywrócono dane z kopii'), findsOneWidget);
    final weights = await tester.runAsync(
      () => WeightRepository(db).between('2026-01-01', '2026-12-31'),
    );
    expect(weights, [const WeightEntry(date: '2026-12-01', kg: 80)]);
  });

  testWidgets('a wrong file is reported', (tester) async {
    final files = _FakeFiles()..toPick = '{"hello": 1}';
    await pump(tester, files);
    await tapAndWait(tester, 'Przywróć z kopii');
    expect(find.text('To nie jest plik kopii Kęsika.'), findsOneWidget);
  });
}
