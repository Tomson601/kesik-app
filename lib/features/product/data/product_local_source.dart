import 'package:sqflite/sqflite.dart';

import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';

abstract interface class ProductLocalSource {
  Future<Product?> find(String barcode);
  Future<void> save(Product product);
}

/// Product cache stored in the `products` table.
class SqfliteProductLocalSource implements ProductLocalSource {
  SqfliteProductLocalSource(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  static const _table = 'products';

  @override
  Future<Product?> find(String barcode) async {
    final rows = await _db.query(
      _table,
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return rows.isEmpty ? null : productFromRow(rows.single);
  }

  @override
  Future<void> save(Product product) async {
    await _db.insert(_table, {
      ...productToRow(product),
      'fetched_at': _clock().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Map<String, Object?> productToRow(Product p) => {
    'barcode': p.barcode,
    'name': p.name,
    'brand': p.brand,
    'ingredients': p.ingredients,
    'image_url': p.imageUrl,
    'kcal': p.nutriments.kcal,
    'protein': p.nutriments.protein,
    'fat': p.nutriments.fat,
    'carbs': p.nutriments.carbs,
    'unit': p.unit.symbol,
    'package_quantity': p.packageQuantity,
    'serving_quantity': p.servingQuantity,
  };

  static Product productFromRow(Map<String, Object?> row) => Product(
    barcode: row['barcode']! as String,
    name: row['name'] as String?,
    brand: row['brand'] as String?,
    ingredients: row['ingredients'] as String?,
    imageUrl: row['image_url'] as String?,
    nutriments: Nutriments(
      kcal: (row['kcal'] as num?)?.toDouble(),
      protein: (row['protein'] as num?)?.toDouble(),
      fat: (row['fat'] as num?)?.toDouble(),
      carbs: (row['carbs'] as num?)?.toDouble(),
    ),
    unit: NutritionUnit.fromSymbol(row['unit'] as String?),
    packageQuantity: (row['package_quantity'] as num?)?.toDouble(),
    servingQuantity: (row['serving_quantity'] as num?)?.toDouble(),
  );
}
