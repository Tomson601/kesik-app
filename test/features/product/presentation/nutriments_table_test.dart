import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/product/presentation/nutriments_table.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows "brak danych" for missing values, not 0', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NutrimentsTable(nutriments: Nutriments(kcal: 61, fat: 3)),
        ),
      ),
    );

    expect(find.text('61 kcal'), findsOneWidget);
    expect(find.text('3 g'), findsOneWidget);
    expect(find.text('brak danych'), findsNWidgets(2));
    expect(find.text('0 g'), findsNothing);
  });
}
