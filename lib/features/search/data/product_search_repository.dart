import 'package:sqflite/sqflite.dart';

import '../../../core/models/product.dart';
import '../../catalog/data/generic_food_catalog.dart';
import '../../catalog/domain/generic_food.dart';
import '../../product/data/product_local_source.dart';
import '../domain/search_text.dart';
import 'bundled_product_source.dart';

/// Searches products offline: the local cache (products the user already
/// opened) first, then generic foods and dishes, then the bundled database.
class ProductSearchRepository {
  ProductSearchRepository({required this._cacheDb, this.bundled, this.generic});

  final Database _cacheDb;
  final BundledProductSource? bundled;
  final GenericFoodCatalog? generic;

  /// With [store] only products of that store (all of them, by popularity,
  /// when [query] is empty).
  Future<List<Product>> search(
    String query, {
    int limit = 40,
    String? store,
  }) async {
    final tokens = searchTokens(query);
    if (tokens.isEmpty && store == null) return const [];

    final cached = (await _searchCache(tokens))
        .where((p) => store == null || p.stores.contains(store))
        .toList();
    final lemmas = await bundled?.lemmasFor(tokens) ?? const {};
    final generics = <Product>[
      for (final f
          in generic?.search(tokens, lemmas: lemmas, store: store) ??
              const <GenericFood>[])
        f.toProduct(),
    ];
    final fromBundle =
        await bundled?.search(tokens, limit: limit, store: store) ?? const [];
    final seen = <String>{};
    return <Product>[
      for (final p in [...cached, ...generics, ...fromBundle])
        if (seen.add(p.barcode)) p,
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
