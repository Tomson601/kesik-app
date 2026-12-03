import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/network/network_exceptions.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/product/presentation/product_providers.dart';
import 'package:kesik/features/product/presentation/product_screen.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpProduct(
  WidgetTester tester,
  Future<Product> Function() load,
) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        productProvider('590').overrideWith((ref) => load()),
        bundledProductSourceProvider.overrideWith((ref) async => null),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const ProductScreen(barcode: '590'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('drink is shown per 100 ml with package portion', (tester) async {
    await pumpProduct(
      tester,
      () async => const Product(
        barcode: '590',
        name: 'Napój gazowany o bardzo długiej nazwie produktu testowego',
        brand: 'Marka',
        unit: NutritionUnit.milliliters,
        packageQuantity: 500,
        nutriments: Nutriments(kcal: 42, protein: 0, fat: 0, carbs: 10.6),
      ),
    );

    expect(find.text('Wartości odżywcze w 100 ml'), findsOneWidget);
    expect(find.text('Opakowanie · 500 ml'), findsOneWidget);
    expect(find.text('Dodaj · 42 kcal'), findsOneWidget);

    await tester.tap(find.text('Opakowanie · 500 ml'));
    await tester.pumpAndSettle();
    expect(find.text('Dodaj · 210 kcal'), findsOneWidget);

    // 2 cans.
    await tester.ensureVisible(find.byTooltip('Więcej'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Więcej'));
    await tester.tap(find.byTooltip('Więcej'));
    await tester.pumpAndSettle();
    expect(find.text('× 2'), findsOneWidget);
    expect(find.text('2 × 500 ml = 1000 ml'), findsOneWidget);
    expect(find.text('Dodaj · 420 kcal'), findsOneWidget);
    expect(
      tester.widget<ChoiceChip>(find.byType(ChoiceChip).at(1)).selected,
      isTrue,
      reason: 'the package chip stays selected',
    );
  });

  testWidgets('offline error offers retry and manual add', (tester) async {
    await pumpProduct(tester, () async => throw const NoConnectionException());

    expect(find.text('Spróbuj ponownie'), findsOneWidget);
    await tester.tap(find.text('Dodaj produkt ręcznie'));
    await tester.pumpAndSettle();

    expect(find.text('Nowy produkt'), findsOneWidget);
    expect(
      find.widgetWithText(TextField, '590'),
      findsOneWidget,
      reason: 'barcode is pre-filled',
    );
  });
}
