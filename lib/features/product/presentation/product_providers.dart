import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/models/product.dart';
import '../../../core/network/network_providers.dart';
import '../data/product_local_source.dart';
import '../data/product_remote_source.dart';
import '../../search/presentation/search_providers.dart';
import '../data/product_repository.dart';

final productRepositoryProvider = FutureProvider<ProductRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  final bundled = await ref.watch(bundledProductSourceProvider.future);
  return ProductRepository(
    local: SqfliteProductLocalSource(db),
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
