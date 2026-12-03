import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/label_ocr/data/label_text_recognizer.dart';
import 'package:kesik/features/label_ocr/domain/nutrition_label_parser.dart';
import 'package:kesik/features/label_ocr/presentation/label_ocr_providers.dart';
import 'package:kesik/features/product/presentation/product_form_screen.dart';
import 'package:kesik/features/search/presentation/search_providers.dart';
import 'package:material_ui/material_ui.dart';

class FakePicker implements LabelImagePicker {
  FakePicker({this.deny = false});

  final bool deny;
  LabelImageSource? asked;

  @override
  Future<String?> pick(LabelImageSource source) async {
    asked = source;
    if (deny) throw const CameraAccessDenied();
    return 'label.jpg';
  }
}

class FakeRecognizer implements LabelTextRecognizer {
  FakeRecognizer(this.text);

  final String text;

  @override
  Future<List<OcrLine>> recognize(String imagePath) async => [
    for (final line in text.split('\n')) OcrLine(line),
  ];
}

void main() {
  Future<void> pumpForm(
    WidgetTester tester, {
    required LabelImagePicker picker,
    String text = '',
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bundledProductSourceProvider.overrideWith((ref) async => null),
          labelImagePickerProvider.overrideWithValue(picker),
          labelTextRecognizerProvider.overrideWithValue(FakeRecognizer(text)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ProductFormScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Skanuj etykietę'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skanuj etykietę'));
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester, String label) =>
      tester.widget<TextField>(find.widgetWithText(TextField, label));

  testWidgets('a label photo fills the nutrition fields to check', (
    tester,
  ) async {
    final picker = FakePicker();
    await pumpForm(
      tester,
      picker: picker,
      text:
          'Wartość energetyczna 1569 kJ / 373 kcal\nTłuszcz 7,0 g\n'
          'Węglowodany 60 g\nBiałko 12,5 g',
    );
    await tester.tap(find.text('Zrób zdjęcie'));
    await tester.pumpAndSettle();

    expect(picker.asked, LabelImageSource.camera);
    expect(field(tester, 'Energia (kcal)').controller!.text, '373');
    expect(field(tester, 'Białko (g)').controller!.text, '12,5');
    expect(field(tester, 'Tłuszcze (g)').controller!.text, '7');
    expect(field(tester, 'Węglowodany (g)').controller!.text, '60');
    expect(find.text('Z etykiety, sprawdź'), findsNWidgets(4));
    expect(
      find.text('Uzupełniono 4 z 4 wartości. Sprawdź je przed zapisem.'),
      findsOneWidget,
    );

    // Editing a field clears its "from label" hint.
    await tester.enterText(find.widgetWithText(TextField, 'Białko (g)'), '13');
    await tester.pumpAndSettle();
    expect(find.text('Z etykiety, sprawdź'), findsNWidgets(3));
  });

  testWidgets('an unreadable photo explains what to do', (tester) async {
    await pumpForm(tester, picker: FakePicker(), text: 'Składniki: mąka');
    await tester.tap(find.text('Wybierz z galerii'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Nie udało się odczytać wartości'),
      findsOneWidget,
    );
    expect(field(tester, 'Energia (kcal)').controller!.text, isEmpty);
  });

  testWidgets('refused camera access is handled', (tester) async {
    await pumpForm(tester, picker: FakePicker(deny: true));
    await tester.tap(find.text('Zrób zdjęcie'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Brak dostępu do aparatu'), findsOneWidget);
  });
}
