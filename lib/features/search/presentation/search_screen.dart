import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../../core/strings.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../food_recognition/presentation/food_recognition_screen.dart';
import '../../diary/domain/meal_type.dart';
import '../../product/presentation/product_form_screen.dart';
import '../../product/presentation/product_image.dart';
import '../../product/presentation/product_providers.dart';
import '../../product/presentation/product_screen.dart';
import '../../scanner/presentation/scanner_screen.dart';
import '../../stores/presentation/store_badge.dart';
import 'search_providers.dart';

/// Offline product search (cache + bundled DB) with a shortcut to the
/// barcode scanner.
///
/// With [pickMode] (recipe ingredients) the screen pops with the chosen
/// [Product] instead of opening it.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    this.mealType,
    this.pickMode = false,
    this.planDate,
  });

  final MealType? mealType;
  final bool pickMode;

  /// Opened from the planner: products are added to the plan on this day.
  final DateTime? planDate;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  /// Store filter (store id), null for all stores.
  String? _store;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value.trim());
    });
    setState(() {}); // clear button visibility
  }

  void _open(Product product) {
    if (widget.pickMode) {
      Navigator.of(context).pop(product);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductScreen(
          barcode: product.barcode,
          mealType: widget.mealType,
          planDate: widget.planDate,
        ),
      ),
    );
  }

  void _openCatalog() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          CatalogScreen(mealType: widget.mealType, planDate: widget.planDate),
    ),
  );

  Future<void> _addOwn({String? barcode}) async {
    final navigator = Navigator.of(context);
    final result = await navigator.push<Object?>(
      MaterialPageRoute(builder: (_) => ProductFormScreen(barcode: barcode)),
    );
    if (result is Product && mounted) _open(result);
  }

  Future<void> _scan() async {
    if (!widget.pickMode) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScannerScreen(mealType: widget.mealType),
        ),
      );
      return;
    }
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const ScannerScreen(returnBarcode: true),
      ),
    );
    if (code == null || !mounted) return;
    try {
      final repository = await ref.read(productRepositoryProvider.future);
      final product = await repository.getByBarcode(code);
      if (mounted) _open(product);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(S.scanError),
          action: SnackBarAction(
            label: S.addManually,
            onPressed: () => _addOwn(barcode: code),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = ref.watch(
      productSearchProvider((query: _query, store: _store)),
    );
    final browsing = _query.isEmpty && _store == null;
    final title = widget.pickMode
        ? S.pickIngredient
        : widget.mealType == null
        ? S.searchTitle
        : '${S.searchTitle} · ${S.mealType(widget.mealType!)}';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (!widget.pickMode)
            IconButton(
              tooltip: S.dishPhoto,
              icon: const Icon(Icons.restaurant_rounded),
              onPressed: () => recognizeDish(
                context,
                ref,
                mealType: widget.mealType,
                planDate: widget.planDate,
              ),
            ),
          IconButton(
            tooltip: S.scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: _scan,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: S.searchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                        },
                      ),
              ),
              onChanged: _onChanged,
            ),
          ),
          StoreFilterBar(
            selected: _store,
            allLabel: S.allStores,
            onSelected: (id) => setState(() => _store = id),
          ),
          Expanded(
            child: switch (results) {
              AsyncData(:final value) when value.isEmpty => _Message(
                browsing ? S.searchEmptyStart : S.noResults,
                action: Column(
                  children: [
                    if (!widget.pickMode) ...[
                      FilledButton.tonalIcon(
                        onPressed: _openCatalog,
                        icon: const Icon(Icons.menu_book_rounded),
                        label: const Text(S.catalog),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      onPressed: _addOwn,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(S.addOwnProduct),
                    ),
                  ],
                ),
              ),
              AsyncData(:final value) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [
                  if (browsing && !widget.pickMode)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: const Icon(Icons.menu_book_rounded),
                          title: const Text(S.catalog),
                          subtitle: const Text(S.catalogHint),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _openCatalog,
                        ),
                      ),
                    ),
                  if (browsing)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                      child: Text(
                        S.recentProducts,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < value.length; i++) ...[
                          if (i > 0) const Divider(indent: 16, endIndent: 16),
                          _ResultTile(
                            product: value[i],
                            onTap: () => _open(value[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton.icon(
                      onPressed: _addOwn,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(S.addOwnProduct),
                    ),
                  ),
                ],
              ),
              AsyncError() => const _Message(S.searchError),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = [
      if (product.source == ProductSource.generic) S.genericBadge,
      if (product.isUserProduct) S.ownBadge,
      if (product.isRecipe) S.recipeBadge,
      if (product.brand != null) product.brand!,
      S.per100Short(product.unit),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            ProductImage(
              barcode: product.barcode,
              imageUrl: product.imageUrl,
              photoPath: product.photoPath,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name ?? S.unnamedProduct,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    children: [
                      if (product.stores.isNotEmpty) ...[
                        StoreBadges(product.stores, size: 16),
                        const SizedBox(width: 2),
                      ],
                      Expanded(
                        child: Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              formatKcal(product.nutriments.kcal),
              style: theme.textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
