import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../../core/network/network_exceptions.dart';
import 'product_local_source.dart';
import 'product_remote_source.dart';

/// Looks a product up by barcode in an offline source.
typedef ProductFinder = Future<Product?> Function(String barcode);

/// Product lookup:
/// 1. local cache (products the user already opened, user corrections),
///    then generic foods (ids `g:...`),
/// 2. Open Food Facts API (full data incl. image and ingredients; cached),
/// 3. bundled offline database, when the API fails (offline, error or
///    unknown to the API).
class ProductRepository {
  ProductRepository({
    required this._local,
    required this._remote,
    ProductFinder? offlineFallback,
    this._generic,
  }) : _fallback = offlineFallback;

  final ProductLocalSource _local;
  final ProductRemoteSource _remote;
  final ProductFinder? _fallback;
  final ProductFinder? _generic;

  /// Throws a [NetworkException] when the product is found nowhere.
  Future<Product> getByBarcode(String barcode) async {
    final cached = await _local.find(barcode);
    if (cached != null) return cached;
    final generic = await _generic?.call(barcode);
    if (generic != null) return generic;
    // Generated ids of user products are unknown anywhere else.
    if (!isRealBarcode(barcode)) throw const NotFoundException();

    try {
      final product = await _remote.fetch(barcode);
      await _local.save(product);
      return product;
    } on NetworkException {
      final offline = await _fallback?.call(barcode);
      if (offline != null) return offline;
      rethrow;
    }
  }
}
