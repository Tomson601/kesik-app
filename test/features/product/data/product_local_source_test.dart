import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/nutrition_unit.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/features/product/data/product_local_source.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('saves and finds products, keeping null macros', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final source = SqfliteProductLocalSource(db);

    const product = Product(
      barcode: '590',
      name: 'Chleb',
      nutriments: Nutriments(kcal: 240, carbs: 48),
      unit: NutritionUnit.milliliters,
      packageQuantity: 500,
    );
    expect(await source.find('590'), isNull);

    await source.save(product);
    expect(await source.find('590'), product);

    await source.save(product.copyWith(name: 'Chleb żytni'));
    expect((await source.find('590'))!.name, 'Chleb żytni');
  });
}
