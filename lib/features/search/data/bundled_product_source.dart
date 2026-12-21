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
    'ingredients',
    'image_url',
    'stores',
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

  /// Number of image shard databases (0 when images are not bundled).
  Future<int> imageShards() async {
    final rows = await _db.query(
      'meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['image_shards'],
    );
    return rows.isEmpty ? 0 : int.tryParse('${rows.single['value']}') ?? 0;
  }

  /// Base forms (lemmas) of each normalized token, from the PoliMorf
  /// inflection table; a token is always its own lemma too.
  Future<Map<String, Set<String>>> lemmasFor(List<String> tokens) async {
    final result = {
      for (final t in tokens) t: {t},
    };
    if (tokens.isEmpty) return result;
    final rows = await _db.query(
      'word_forms',
      where: 'form IN (${List.filled(tokens.length, '?').join(', ')})',
      whereArgs: tokens,
    );
    for (final row in rows) {
      final lemmas = (row['lemmas']! as String).split(' ');
      result[row['form']! as String]!.addAll(lemmas);
    }
    return result;
  }

  /// Products matching every token, either as a substring of the name/brand
  /// (partial typing: "masl") or by base form ("masłem" -> "masło").
  /// Names that start with the first token come first, then by popularity.
  ///
  /// With [store] only that store's products; then empty [tokens] lists its
  /// most popular ones.
  Future<List<Product>> search(
    List<String> tokens, {
    int limit = 40,
    String? store,
  }) async {
    if (tokens.isEmpty && store == null) return const [];
    final lemmas = await lemmasFor(tokens);
    final conditions = <String>[];
    final args = <Object>[];
    if (store != null) {
      conditions.add("(',' || stores || ',') LIKE ?");
      args.add('%,$store,%');
    }
    for (final token in tokens) {
      final alternatives = ['search_text LIKE ?'];
      args.add('%$token%');
      for (final lemma in lemmas[token]!) {
        alternatives.add('search_lemmas LIKE ?');
        args.add('% $lemma %');
      }
      conditions.add('(${alternatives.join(' OR ')})');
    }
    final rows = await _db.rawQuery(
      'SELECT ${_columns.join(', ')} FROM products '
      'WHERE ${conditions.join(' AND ')} '
      'ORDER BY (search_text LIKE ?) DESC, popularity DESC LIMIT ?',
      [...args, '${tokens.isEmpty ? '' : tokens.first}%', limit],
    );
    return rows.map(SqfliteProductLocalSource.productFromRow).toList();
  }
}
