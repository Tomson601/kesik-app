import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/strings.dart';

void main() {
  test('Polish plurals', () {
    expect(S.itemsCount(1), '1 produkt');
    expect(S.itemsCount(3), '3 produkty');
    expect(S.itemsCount(12), '12 produktów');
    expect(S.itemsCount(22), '22 produkty');
    expect(S.ingredientsCount(1), '1 składnik');
    expect(S.ingredientsCount(4), '4 składniki');
    expect(S.ingredientsCount(5), '5 składników');
  });
}
