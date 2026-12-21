import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../../core/network/network_providers.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../search/presentation/search_providers.dart';
import '../data/product_local_source.dart';
import '../data/product_remote_source.dart';
import '../data/product_repository.dart';

final productLocalSourceProvider = FutureProvider<SqfliteProductLocalSource>(
  (ref) async =>
      SqfliteProductLocalSource(await ref.watch(databaseProvider.future)),
);

final productRepositoryProvider = FutureProvider<ProductRepository>((
  ref,
) async {
  final bundled = await ref.watch(bundledProductSourceProvider.future);
  final catalog = await ref.watch(genericFoodCatalogProvider.future);
  return ProductRepository(
    generic: (id) async => catalog.byProductId(id)?.toProduct(),
    local: await ref.watch(productLocalSourceProvider.future),
    remote: OffProductRemoteSource(ref.watch(offClientProvider)),
    offlineFallback: bundled?.find,
  );
});

final productProvider = FutureProvider.autoDispose.family<Product, String>((
  ref,
  barcode,
) async {
  final repository = await ref.watch(productRepositoryProvider.future);
  return repository.getByBarcode(barcode);
});

/// The user's own products ("Moje produkty").
final userProductsProvider = FutureProvider.autoDispose<List<Product>>((
  ref,
) async {
  final local = await ref.watch(productLocalSourceProvider.future);
  return local.userProducts();
});

/// Saves and deletes user products and refreshes everything showing them.
class UserProductController {
  UserProductController(this._ref);

  final Ref _ref;

  Future<Product> save(Product product) async {
    final saved = product.copyWith(source: ProductSource.user);
    final local = await _ref.read(productLocalSourceProvider.future);
    await local.save(saved);
    _refresh(saved.barcode);
    return saved;
  }

  Future<void> delete(String barcode) async {
    final local = await _ref.read(productLocalSourceProvider.future);
    await local.delete(barcode);
    _refresh(barcode);
  }

  void _refresh(String barcode) {
    _ref
      ..invalidate(productProvider(barcode))
      ..invalidate(userProductsProvider)
      ..invalidate(productSearchProvider);
  }
}

final userProductControllerProvider = Provider<UserProductController>(
  UserProductController.new,
);
