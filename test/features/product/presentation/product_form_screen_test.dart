import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/models/product_source.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/product/presentation/product_form_screen.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/test_database.dart';

void main() {
  late Database db;

  setUp(() async {
    db = await openTestDatabase();
  });

  tearDown(() => db.close());

  /// Opens the form from a home button and records what it pops with.
  Future<List<Object?>> pumpForm(
    WidgetTester tester, {
    Product? initial,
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
                      builder: (_) => ProductFormScreen(initial: initial),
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

  Finder field(String label) => find.widgetWithText(TextField, label);

  testWidgets('validates, then saves a new user product', (tester) async {
    final results = await pumpForm(tester);

    await tester.ensureVisible(find.text('Zapisz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();
    expect(find.text('To pole jest wymagane.'), findsNWidgets(2));
    expect(results, isEmpty);

    await tester.enterText(field('Nazwa'), 'Chleb wiejski');
    await tester.enterText(field('Energia (kcal)'), '240');
    await tester.enterText(field('Węglowodany (g)'), '48,5');
    await tester.enterText(field('Porcja (g)'), '40');
    // Error texts went away, so the layout shrank: settle before scrolling.
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    final saved = results.single! as Product;
    expect(saved.name, 'Chleb wiejski');
    expect(saved.source, ProductSource.user);
    expect(saved.servingQuantity, 40);

    final stored = await tester.runAsync(
      () => SqfliteProductLocalSource(db).userProducts(),
    );
    expect(stored!.single.nutriments, const Nutriments(kcal: 240, carbs: 48.5));
  });

  testWidgets('correcting an Open Food Facts product saves an own version', (
    tester,
  ) async {
    const off = Product(
      barcode: '5904988313358',
      name: 'Dzik White',
      nutriments: Nutriments(kcal: 2),
    );
    final results = await pumpForm(tester, initial: off);

    expect(find.text('Edytuj produkt'), findsOneWidget);
    expect(find.byTooltip('Usuń produkt'), findsNothing);
    await tester.enterText(field('Energia (kcal)'), '3');
    await tester.ensureVisible(find.text('Zapisz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz'));
    await tester.pumpAndSettle();

    final saved = results.single! as Product;
    expect(saved.barcode, off.barcode, reason: 'barcode is kept');
    expect(saved.nutriments.kcal, 3);
    expect(saved.isUserProduct, isTrue);
  });
}
