import '../../../core/models/product.dart';
import '../../../core/network/network_exceptions.dart';
import '../../../core/network/off_client.dart';
import 'off_product_parser.dart';

abstract interface class ProductRemoteSource {
  /// Throws a [NetworkException] (incl. [NotFoundException]).
  Future<Product> fetch(String barcode);
}

class OffProductRemoteSource implements ProductRemoteSource {
  OffProductRemoteSource(this._client);

  final OffClient _client;

  @override
  Future<Product> fetch(String barcode) async {
    final json = await _client.getProductJson(barcode);
    final product = parseOffProductResponse(json, barcode: barcode);
    if (product == null) throw NotFoundException(barcode);
    return product;
  }
}
