import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/bundled_products_db.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/models/product.dart';
import '../data/bundled_product_source.dart';
import '../data/product_search_repository.dart';

/// The bundled offline database, or null if it cannot be opened (the app
/// then works with the cache and the API only).
final bundledProductSourceProvider = FutureProvider<BundledProductSource?>((
  ref,
) async {
  try {
    return BundledProductSource(await openBundledProductsDb());
  } catch (e) {
    debugPrint('Bundled product DB unavailable: $e');
    return null;
  }
});

final productSearchRepositoryProvider = FutureProvider<ProductSearchRepository>(
  (ref) async {
    return ProductSearchRepository(
      cacheDb: await ref.watch(databaseProvider.future),
      bundled: await ref.watch(bundledProductSourceProvider.future),
    );
  },
);

final productSearchProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) async {
      final repository = await ref.watch(
        productSearchRepositoryProvider.future,
      );
      return query.trim().isEmpty
          ? repository.recent()
          : repository.search(query);
    });
