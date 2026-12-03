import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/search/domain/search_text.dart';

void main() {
  test('normalizeForSearch folds Polish letters and punctuation', () {
    expect(normalizeForSearch('Żółć Łąka'), 'zolc laka');
    expect(normalizeForSearch('Jogurt  "Pitny" 2,5%!'), 'jogurt pitny 2 5');
    expect(normalizeForSearch('Crème Brûlée'), 'creme brulee');
    expect(normalizeForSearch('  '), '');
  });

  test('searchTokens splits a query into normalized words', () {
    expect(searchTokens('  Masło   EXTRA '), ['maslo', 'extra']);
    expect(searchTokens('!!!'), isEmpty);
  });
}
