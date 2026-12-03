import 'package:sqflite/sqflite.dart';

import '../../../core/models/product.dart';
import '../../product/data/product_local_source.dart';
import '../domain/search_text.dart';
import 'bundled_product_source.dart';

/// Searches products offline: the local cache (products the user already
/// opened) first, then the bundled database.
class ProductSearchRepository {
  ProductSearchRepository({required this._cacheDb, this.bundled});

  final Database _cacheDb;
  final BundledProductSource? bundled;

  Future<List<Product>> search(String query, {int limit = 40}) async {
    final tokens = searchTokens(query);
    if (tokens.isEmpty) return const [];

    final cached = await _searchCache(tokens);
    final seen = {for (final p in cached) p.barcode};
    final fromBundle = await bundled?.search(tokens, limit: limit) ?? const [];
    return [
      ...cached,
      ...fromBundle.where((p) => !seen.contains(p.barcode)),
    ].take(limit).toList();
  }

  /// Recently opened products, newest first (shown before typing).
  Future<List<Product>> recent({int limit = 20}) async {
    final rows = await _cacheDb.query(
      'products',
      orderBy: 'fetched_at DESC',
      limit: limit,
    );
    return rows.map(SqfliteProductLocalSource.productFromRow).toList();
  }

  /// The cache is small (only opened products), so it is filtered in Dart.
  Future<List<Product>> _searchCache(List<String> tokens) async {
    final rows = await _cacheDb.query('products', orderBy: 'fetched_at DESC');
    return rows.map(SqfliteProductLocalSource.productFromRow).where((p) {
      final text = normalizeForSearch('${p.name ?? ''} ${p.brand ?? ''}');
      return tokens.every(text.contains);
    }).toList();
  }
}
