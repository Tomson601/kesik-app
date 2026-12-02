import '../../../core/models/product.dart';
import '../../../core/network/network_exceptions.dart';
import 'product_local_source.dart';
import 'product_remote_source.dart';

/// Offline-first product lookup: local cache first, then Open Food Facts.
class ProductRepository {
  ProductRepository({required this._local, required this._remote});

  final ProductLocalSource _local;
  final ProductRemoteSource _remote;

  /// Throws a [NetworkException] when the product is not cached and cannot
  /// be fetched.
  Future<Product> getByBarcode(String barcode) async {
    final cached = await _local.find(barcode);
    if (cached != null) return cached;

    final product = await _remote.fetch(barcode);
    await _local.save(product);
    return product;
  }
}
