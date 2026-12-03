import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/product.dart';
import '../../../core/strings.dart';
import 'product_form_screen.dart';
import 'product_image.dart';
import 'product_providers.dart';
import 'product_screen.dart';

enum _Action { edit, delete }

/// The user's own products, with edit and delete.
class MyProductsScreen extends ConsumerWidget {
  const MyProductsScreen({super.key});

  static Future<void> openForm(BuildContext context, {Product? initial}) =>
      Navigator.of(context).push<Object?>(
        MaterialPageRoute(builder: (_) => ProductFormScreen(initial: initial)),
      );

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    if (!await confirmDeleteProduct(context, product)) return;
    await ref.read(userProductControllerProvider).delete(product.barcode);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.productDeleted)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final products = ref.watch(userProductsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(S.myProducts)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(S.addOwnProduct),
      ),
      body: switch (products) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              S.myProductsEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < value.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: ProductImage(
                        barcode: value[i].barcode,
                        imageUrl: value[i].imageUrl,
                        photoPath: value[i].photoPath,
                      ),
                      title: Text(
                        value[i].name ?? S.unnamedProduct,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          if (value[i].brand != null) value[i].brand!,
                          '${formatKcal(value[i].nutriments.kcal)} / '
                              '${S.per100Short(value[i].unit)}',
                        ].join(' · '),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ProductScreen(barcode: value[i].barcode),
                        ),
                      ),
                      trailing: PopupMenuButton<_Action>(
                        onSelected: (action) => switch (action) {
                          _Action.edit => openForm(context, initial: value[i]),
                          _Action.delete => _delete(context, ref, value[i]),
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: _Action.edit,
                            child: Text(S.edit),
                          ),
                          PopupMenuItem(
                            value: _Action.delete,
                            child: Text(S.delete),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        AsyncError() => const Center(child: Text(S.genericError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
