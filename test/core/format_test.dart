import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/format.dart';
import 'package:kesik/core/models/nutrition_unit.dart';

void main() {
  test('Polish number formatting', () {
    expect(formatKcal(1878), '1878 kcal');
    expect(formatKcal(12345), '12\u00a0345 kcal');
    expect(formatGrams(12.5), '12,5 g');
    expect(formatGrams(3), '3 g');
    expect(formatAmount(330, NutritionUnit.milliliters), '330 ml');
    expect(formatInteger(9999.4), '9999');
  });

  test('missing values read "brak danych"', () {
    expect(formatKcal(null), 'brak danych');
    expect(formatGrams(null), 'brak danych');
    expect(formatAmount(null, NutritionUnit.grams), 'brak danych');
  });
}
