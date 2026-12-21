import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/bundled_products_db.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/models/product.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../data/bundled_image_store.dart';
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

/// Number of image pack shards for the bundled dataset (0: no image pack).
final imageShardsProvider = FutureProvider<int>((ref) async {
  final source = await ref.watch(bundledProductSourceProvider.future);
  return source == null ? 0 : source.imageShards();
});

/// Thumbnails from the downloaded image pack, or null when the dataset has
/// none. Invalidate after downloading or deleting the pack.
final bundledImageStoreProvider = FutureProvider<BundledImageStore?>((
  ref,
) async {
  final shards = await ref.watch(imageShardsProvider.future);
  if (shards <= 0) return null;
  final store = BundledImageStore(shards: shards);
  ref.onDispose(store.close);
  return store;
});

/// Thumbnail bytes for a barcode from the bundled image store.
final bundledImageProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>((ref, barcode) async {
      final store = await ref.watch(bundledImageStoreProvider.future);
      return store?.imageFor(barcode);
    });

final productSearchRepositoryProvider = FutureProvider<ProductSearchRepository>(
  (ref) async {
    return ProductSearchRepository(
      cacheDb: await ref.watch(databaseProvider.future),
      bundled: await ref.watch(bundledProductSourceProvider.future),
      generic: await ref.watch(genericFoodCatalogProvider.future),
    );
  },
);

/// Search results for a query, optionally limited to one store (store id).
/// Without both: recently opened products.
final productSearchProvider = FutureProvider.autoDispose
    .family<List<Product>, ({String query, String? store})>((ref, args) async {
      final repository = await ref.watch(
        productSearchRepositoryProvider.future,
      );
      return args.query.trim().isEmpty && args.store == null
          ? repository.recent()
          : repository.search(args.query, store: args.store);
    });
