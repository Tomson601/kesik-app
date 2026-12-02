import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/network/network_exceptions.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/product/data/product_remote_source.dart';
import 'package:kesik/features/product/data/product_repository.dart';

class FakeLocal implements ProductLocalSource {
  final store = <String, Product>{};

  @override
  Future<Product?> find(String barcode) async => store[barcode];

  @override
  Future<void> save(Product product) async => store[product.barcode] = product;
}

class FakeRemote implements ProductRemoteSource {
  FakeRemote({this.product, this.error});

  final Product? product;
  final NetworkException? error;
  int calls = 0;

  @override
  Future<Product> fetch(String barcode) async {
    calls++;
    if (error != null) throw error!;
    return product!;
  }
}

void main() {
  const product = Product(barcode: '590', name: 'Mleko');

  test('returns cached product without calling the API', () async {
    final local = FakeLocal()..store['590'] = product;
    final remote = FakeRemote(error: const NoConnectionException());
    final repo = ProductRepository(local: local, remote: remote);

    expect(await repo.getByBarcode('590'), product);
    expect(remote.calls, 0);
  });

  test('fetches from API on cache miss and caches the result', () async {
    final local = FakeLocal();
    final remote = FakeRemote(product: product);
    final repo = ProductRepository(local: local, remote: remote);

    expect(await repo.getByBarcode('590'), product);
    expect(local.store['590'], product);
    expect(remote.calls, 1);

    await repo.getByBarcode('590');
    expect(remote.calls, 1, reason: 'second lookup should hit the cache');
  });

  test('propagates no-connection error on cache miss', () {
    final repo = ProductRepository(
      local: FakeLocal(),
      remote: FakeRemote(error: const NoConnectionException()),
    );
    expect(repo.getByBarcode('590'), throwsA(isA<NoConnectionException>()));
  });

  test('propagates not-found and caches nothing', () async {
    final local = FakeLocal();
    final repo = ProductRepository(
      local: local,
      remote: FakeRemote(error: const NotFoundException()),
    );
    await expectLater(
      repo.getByBarcode('590'),
      throwsA(isA<NotFoundException>()),
    );
    expect(local.store, isEmpty);
  });
}
