import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/features/diary/domain/quick_portions.dart';

void main() {
  test('only 100 when nothing else is known', () {
    expect(quickPortionsFor(const Product(barcode: '1')), [
      const QuickPortion(QuickPortionKind.hundred, 100),
    ]);
  });

  test('serving and package when both known and distinct', () {
    expect(
      quickPortionsFor(
        const Product(barcode: '1', servingQuantity: 30, packageQuantity: 250),
      ),
      [
        const QuickPortion(QuickPortionKind.hundred, 100),
        const QuickPortion(QuickPortionKind.serving, 30),
        const QuickPortion(QuickPortionKind.package, 250),
      ],
    );
  });

  test('serving equal to package is shown once, as package', () {
    expect(
      quickPortionsFor(
        const Product(barcode: '1', servingQuantity: 330, packageQuantity: 330),
      ),
      [
        const QuickPortion(QuickPortionKind.hundred, 100),
        const QuickPortion(QuickPortionKind.package, 330),
      ],
    );
  });

  test('values equal to 100 are not duplicated', () {
    expect(
      quickPortionsFor(
        const Product(barcode: '1', servingQuantity: 100, packageQuantity: 100),
      ),
      [const QuickPortion(QuickPortionKind.hundred, 100)],
    );
  });
}
