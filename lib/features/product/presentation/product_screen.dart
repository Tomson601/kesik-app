import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/product.dart';
import '../../../core/network/network_exceptions.dart';
import '../../../core/strings.dart';
import '../../diary/presentation/add_to_diary_form.dart';
import 'nutriments_table.dart';
import 'product_providers.dart';

class ProductScreen extends ConsumerWidget {
  const ProductScreen({super.key, required this.barcode});

  final String barcode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productProvider(barcode));
    return Scaffold(
      appBar: AppBar(title: const Text(S.productTitle)),
      body: product.when(
        data: (p) => _ProductDetails(product: p),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ProductError(
          error: error,
          onRetry: () => ref.invalidate(productProvider(barcode)),
        ),
      ),
    );
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final imageUrl = product.imageUrl;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  imageUrl,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    width: 88,
                    height: 88,
                    child: Icon(Icons.image_not_supported_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name ?? S.unnamedProduct,
                    style: theme.textTheme.titleLarge,
                  ),
                  if (product.brand != null)
                    Text(product.brand!, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    '${S.barcode}: ${product.barcode}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(S.per100g, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        NutrimentsTable(nutriments: product.nutriments),
        const SizedBox(height: 24),
        Text(S.ingredients, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(product.ingredients ?? S.noData),
        const SizedBox(height: 24),
        AddToDiaryForm(
          product: product,
          onAdded: () {
            final messenger = ScaffoldMessenger.of(context);
            Navigator.of(context).popUntil((route) => route.isFirst);
            messenger.showSnackBar(
              const SnackBar(content: Text(S.addedToDiary)),
            );
          },
        ),
      ],
    );
  }
}

class _ProductError extends StatelessWidget {
  const _ProductError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, message, canRetry) = switch (error) {
      NoConnectionException() => (Icons.wifi_off, S.noConnection, true),
      NotFoundException() => (Icons.search_off, S.productNotFound, false),
      _ => (Icons.error_outline, S.genericError, true),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (canRetry)
              FilledButton(onPressed: onRetry, child: const Text(S.retry)),
            const SizedBox(height: 8),
            // Phase 2: manual product entry.
            OutlinedButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text(S.manualAddComingSoon)),
              ),
              child: const Text(S.addManually),
            ),
          ],
        ),
      ),
    );
  }
}
