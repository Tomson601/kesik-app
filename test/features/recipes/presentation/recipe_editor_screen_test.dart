import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/recipes/data/recipe_repository.dart';
import 'package:kesik/features/recipes/domain/recipe.dart';
import 'package:kesik/features/recipes/presentation/recipe_editor_screen.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<List<Object?>> pumpEditor(
    WidgetTester tester, {
    Recipe? initial,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final results = <Object?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          bundledProductSourceProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => results.add(
                  await Navigator.of(context).push<Object?>(
                    MaterialPageRoute(
                      builder: (_) => RecipeEditorScreen(initial: initial),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new recipe needs a name and ingredients', (tester) async {
    final results = await pumpEditor(tester);
    expect(find.text('Nowe danie'), findsOneWidget);
    await tapSave(tester);
    expect(find.text('To pole jest wymagane.'), findsOneWidget);
    expect(find.text('Dodaj co najmniej jeden składnik.'), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('edits weights, shows values and saves', (tester) async {
    const recipe = Recipe(
      id: 'r1',
      name: 'Owsianka',
      items: [
        RecipeItem(
          name: 'Płatki owsiane',
          amount: 50,
          per100: Nutriments(kcal: 380, protein: 13, fat: 7, carbs: 60),
        ),
        RecipeItem(
          name: 'Mleko',
          amount: 250,
          per100: Nutriments(kcal: 60, protein: 3.2, fat: 3.2, carbs: 4.7),
        ),
      ],
    );
    final results = await pumpEditor(tester, initial: recipe);

    expect(find.text('Edytuj danie'), findsOneWidget);
    expect(find.text('50 g · 190 kcal'), findsOneWidget);
    // 190 + 150 = 340 kcal in 300 g.
    expect(find.text('113 kcal'), findsOneWidget, reason: 'per 100 g');
    expect(find.text('340 kcal'), findsOneWidget, reason: 'whole dish');

    await tester.enterText(
      find.widgetWithText(TextField, 'Waga po ugotowaniu (g)'),
      '340',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Liczba porcji (opcjonalnie)'),
      '2',
    );
    await tester.pumpAndSettle();
    expect(find.text('100 kcal'), findsOneWidget, reason: 'per 100 g cooked');
    expect(find.text('170 kcal'), findsOneWidget, reason: 'one serving');

    await tapSave(tester);
    final saved = results.single! as Recipe;
    expect(saved.cookedWeight, 340);
    expect(saved.servings, 2);
    final stored = await tester.runAsync(() => RecipeRepository(db).find('r1'));
    expect(stored, saved);
  });

  testWidgets('removing an ingredient updates the values', (tester) async {
    const recipe = Recipe(
      id: 'r1',
      name: 'Kanapka',
      items: [
        RecipeItem(name: 'Chleb', amount: 100, per100: Nutriments(kcal: 250)),
        RecipeItem(name: 'Masło', amount: 10, per100: Nutriments(kcal: 740)),
      ],
    );
    await pumpEditor(tester, initial: recipe);
    expect(find.text('324 kcal'), findsOneWidget);

    await tester.tap(find.byTooltip('Usuń składnik').last);
    await tester.pumpAndSettle();
    expect(find.text('Masło'), findsNothing);
    expect(find.text('250 kcal'), findsWidgets);
  });
}
