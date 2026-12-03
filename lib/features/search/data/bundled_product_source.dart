import 'package:sqflite/sqflite.dart';

import '../../../core/models/product.dart';
import '../../product/data/product_local_source.dart';

/// Read-only offline product database shipped with the app.
class BundledProductSource {
  BundledProductSource(this._db);

  final Database _db;

  static const _columns = [
    'barcode',
    'name',
    'brand',
    'kcal',
    'protein',
    'fat',
    'carbs',
    'unit',
    'package_quantity',
    'serving_quantity',
  ];

  Future<Product?> find(String barcode) async {
    final rows = await _db.query(
      'products',
      columns: _columns,
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return rows.isEmpty
        ? null
        : SqfliteProductLocalSource.productFromRow(rows.single);
  }

  /// Products whose normalized name/brand contains every token. Names that
  /// start with the first token come first, then by popularity.
  Future<List<Product>> search(List<String> tokens, {int limit = 40}) async {
    if (tokens.isEmpty) return const [];
    final where = List.filled(
      tokens.length,
      'search_text LIKE ?',
    ).join(' AND ');
    final rows = await _db.rawQuery(
      'SELECT ${_columns.join(', ')} FROM products WHERE $where '
      'ORDER BY (search_text LIKE ?) DESC, popularity DESC LIMIT ?',
      [for (final t in tokens) '%$t%', '${tokens.first}%', limit],
    );
    return rows.map(SqfliteProductLocalSource.productFromRow).toList();
  }
}
