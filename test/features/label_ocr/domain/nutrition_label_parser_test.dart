import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/label_ocr/domain/nutrition_label_parser.dart';

void main() {
  test('typical Polish label, one row per line, per-portion columns', () {
    final result = parseNutritionLabelText('''
Wartość odżywcza w 100 g w porcji 30 g %RWS*
Wartość energetyczna 1569 kJ / 373 kcal 471 kJ / 112 kcal 6%
Tłuszcz 7,0 g 2,1 g 3%
w tym kwasy tłuszczowe nasycone 1,2 g 0,4 g 2%
Węglowodany 60 g 18 g 7%
w tym cukry 1,1 g 0,3 g 1%
Błonnik 10 g 3,0 g
Białko 13 g 3,9 g 8%
Sól 0,02 g 0,01 g 0%
''');
    expect(
      result.nutriments,
      const Nutriments(kcal: 373, protein: 13, fat: 7, carbs: 60),
    );
    expect(result.foundCount, 4);
  });

  test('columns recognized separately are matched by row position', () {
    OcrLine at(String text, double left, double top) =>
        OcrLine(text, left: left, top: top, width: 120, height: 30);
    // ML Kit order: the label column first, then each value column.
    final lines = [
      at('Wartość energetyczna', 10, 0),
      at('Tłuszcz', 10, 50),
      at('w tym kwasy tłuszczowe nasycone', 10, 100),
      at('Węglowodany', 10, 150),
      at('w tym cukry', 10, 200),
      at('Białko', 10, 250),
      at('Sól', 10, 300),
      at('1046 kJ/250 kcal', 300, 3),
      at('9,0 g', 300, 52),
      at('5,8 g', 300, 101),
      at('33 g', 300, 148),
      at('30 g', 300, 203),
      at('8,2 g', 300, 251),
      at('0,9 g', 300, 299),
      at('523 kJ/125 kcal', 450, 2),
      at('4,5 g', 450, 50),
      at('2,9 g', 450, 100),
      at('16,5 g', 450, 150),
      at('15 g', 450, 200),
      at('4,1 g', 450, 250),
    ];
    expect(
      parseNutritionLabel(lines).nutriments,
      const Nutriments(kcal: 250, protein: 8.2, fat: 9, carbs: 33),
    );
  });

  test('energy given only in kJ is converted', () {
    final n = parseNutritionLabelText('Energia 1500 kJ\nBiałko 5 g').nutriments;
    expect(n.kcal, 358.5);
    expect(n.protein, 5);
  });

  test('"kJ/kcal 1046/250" format', () {
    expect(
      parseNutritionLabelText('Wartość energetyczna kJ/kcal 1046/250')
          .nutriments
          .kcal,
      250,
    );
  });

  test('kcal split from its number and stacked energy rows', () {
    expect(
      parseNutritionLabelText('Wartość energetyczna\n1046 kJ\n250 kcal')
          .nutriments
          .kcal,
      250,
    );
  });

  test('English labels and sub-rows', () {
    final n = parseNutritionLabelText('''
Energy 250 kcal
Fat 9 g
of which saturates 5 g
Carbohydrate 33 g
of which sugars 30 g
Protein 8 g
''').nutriments;
    expect(n, const Nutriments(kcal: 250, protein: 8, fat: 9, carbs: 33));
  });

  test('"<0,5 g", colons and glued units', () {
    final n = parseNutritionLabelText(
      'Tłuszcz: <0,5 g\nWęglowodany:12,5g\nBiałko 0g',
    ).nutriments;
    expect(n.fat, 0.5);
    expect(n.carbs, 12.5);
    expect(n.protein, 0);
  });

  test('implausible values are dropped, missing ones stay null', () {
    final n = parseNutritionLabelText('Białko 250 g\nEnergia 5000 kcal')
        .nutriments;
    expect(n.protein, isNull);
    expect(n.kcal, isNull);
    expect(n.fat, isNull);
  });

  test('text without a nutrition table gives nothing', () {
    final result = parseNutritionLabelText(
      'Składniki: mąka pszenna, cukier, olej rzepakowy, sól.\nNajlepiej spożyć przed: 12.2027',
    );
    expect(result.isEmpty, isTrue);
  });
}
