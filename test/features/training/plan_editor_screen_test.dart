import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/export/data/export_files.dart';
import 'package:kesik/features/export/presentation/export_providers.dart';
import 'package:kesik/features/training/data/training_repository.dart';
import 'package:kesik/features/training/presentation/plan_editor_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

class _FakeFiles implements ExportFiles {
  final shared = <ExportFile>[];
  String? toPick;

  @override
  Future<bool> share(List<ExportFile> files, {required String subject}) async {
    shared.addAll(files);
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
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PlanEditorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('no cycle by default; A/B shows week tabs', (tester) async {
    await pump(tester, _FakeFiles());
    expect(find.text('Bez cyklu'), findsOneWidget);
    expect(find.text('Tydzień B'), findsNothing);

    await tester.tap(find.text('A / B'));
    await tester.pumpAndSettle();
    expect(find.text('Ten tydzień to'), findsOneWidget);
    // Dropdown value and the tab.
    expect(find.text('Tydzień A'), findsWidgets);
    expect(find.text('Tydzień B'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final plan = await tester.runAsync(() => TrainingRepository(db).loadPlan());
    expect(plan!.cycle.length, 2);
    expect(plan.cycle.anchor, isNotNull);
  });

  testWidgets('imports a plan from text and exports it again', (tester) async {
    final files = _FakeFiles()
      ..toPick = 'CYKL: 2\nPON: Push\n- Pompki | 3 x 10\nTYDZIEŃ B\nWT: Pull';
    await pump(tester, files);

    await menu(tester, 'Importuj plan (.txt)');
    expect(find.text('Zastąpić plan?'), findsOneWidget);
    await tester.tap(find.text('Zastąp'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Push · 1 ćwiczenie'), findsOneWidget);
    await tester.tap(find.text('Tydzień B').last);
    await tester.pumpAndSettle();
    expect(find.text('Pull · 0 ćwiczeń'), findsOneWidget);

    await menu(tester, 'Eksportuj plan (.txt)');
    expect(files.shared.single.name, endsWith('.txt'));
    expect(files.shared.single.content, contains('- Pompki | 3 x 10'));
  });

  testWidgets('a bad file shows the line with the error', (tester) async {
    final files = _FakeFiles()..toPick = 'PON: A\nzrób przysiady';
    await pump(tester, files);
    await menu(tester, 'Importuj plan (.txt)');
    expect(find.text('Nie da się wczytać planu'), findsOneWidget);
    expect(find.textContaining('Linia 2:'), findsOneWidget);
  });
}
