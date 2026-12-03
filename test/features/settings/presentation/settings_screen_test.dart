import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:kesik/features/settings/data/settings_repository.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';
import 'package:kesik/features/settings/presentation/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  testWidgets('theme and meal visibility are saved', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          bundledProductSourceProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ciemny'));
    await tester.pumpAndSettle();
    final snack = find.widgetWithText(SwitchListTile, 'Przekąska');
    await tester.ensureVisible(snack);
    await tester.pumpAndSettle();
    await tester.tap(snack);
    await tester.pumpAndSettle();

    // No bundled dataset in this test, so no image pack to download.
    expect(find.text('Niedostępne w tej wersji aplikacji.'), findsOneWidget);

    final saved = await tester.runAsync(() => SettingsRepository(db).load());
    expect(
      saved,
      AppSettings(themeMode: AppThemeMode.dark, hiddenMeals: {MealType.snack}),
    );
  });
}
