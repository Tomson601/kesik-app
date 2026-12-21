import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../../core/network/network_exceptions.dart';
import '../../../core/strings.dart';
import '../../../core/widgets/macro_donut.dart';
import '../../diary/domain/meal_type.dart';
import '../../diary/presentation/add_to_diary_form.dart';
import '../../recipes/presentation/recipe_editor_screen.dart';
import '../../recipes/presentation/recipe_providers.dart';
import 'nutriments_table.dart';
import 'product_form_screen.dart';
import 'product_image.dart';
import 'product_providers.dart';
import '../../stores/domain/store.dart';
import '../../stores/presentation/store_badge.dart';

class ProductScreen extends ConsumerWidget {
  const ProductScreen({
    super.key,
    required this.barcode,
    this.mealType,
    this.planDate,
  });

  /// Name of the planner route: after planning, the app returns there.
  static const plannerRouteName = 'planner';

  final String barcode;

  /// Meal preselected in the add form (e.g. when opened from a meal card).
  final MealType? mealType;

  /// Opened from the planner: the form adds to the plan on this day.
  final DateTime? planDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productProvider(barcode));
    final loaded = product.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text(S.productTitle),
        actions: [
          if (loaded != null)
            IconButton(
              tooltip:
                  loaded.source == ProductSource.off ||
                      loaded.source == ProductSource.generic
                  ? S.correctData
                  : S.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(context, ref, loaded),
            ),
        ],
      ),
      body: product.when(
        data: (p) =>
            _ProductDetails(product: p, mealType: mealType, planDate: planDate),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ProductError(
          error: error,
          onRetry: () => ref.invalidate(productProvider(barcode)),
          onAddManually: () => _addManually(context),
        ),
      ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    final navigator = Navigator.of(context);
    final Widget editor;
    if (product.isRecipe) {
      final repository = await ref.read(recipeRepositoryProvider.future);
      final recipe = await repository.find(product.barcode);
      if (recipe == null) return;
      editor = RecipeEditorScreen(initial: recipe);
    } else {
      editor = ProductFormScreen(initial: product);
    }
    final result = await navigator.push<Object?>(
      MaterialPageRoute(builder: (_) => editor),
    );
    if (result == ProductFormScreen.deleted ||
        result == RecipeEditorScreen.deleted) {
      navigator.pop();
    }
  }

  /// The saved product has this barcode, so the screen reloads with it.
  void _addManually(BuildContext context) {
    Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) =>
            ProductFormScreen(barcode: isRealBarcode(barcode) ? barcode : null),
      ),
    );
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({required this.product, this.mealType, this.planDate});

  final Product product;
  final MealType? mealType;
  final DateTime? planDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _Header(product: product),
        const SizedBox(height: 16),
        _NutritionCard(product: product),
        if (product.isRecipe) _RecipePartialNote(recipeId: product.barcode),
        if (product.ingredients != null) ...[
          const SizedBox(height: 16),
          _SectionCard(
            title: product.isRecipe ? S.recipeIngredients : S.ingredients,
            child: Text(
              product.ingredients!,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _SectionCard(
          title: planDate == null ? S.addToDiary : S.addToPlan,
          child: AddToDiaryForm(
            product: product,
            initialMealType: mealType,
            planDate: planDate,
            onPlanned: (day) {
              final messenger = ScaffoldMessenger.of(context);
              if (planDate != null) {
                Navigator.of(context).popUntil(
                  (route) =>
                      route.settings.name == ProductScreen.plannerRouteName ||
                      route.isFirst,
                );
              }
              messenger.showSnackBar(
                SnackBar(content: Text(S.plannedFor(S.shortDate(day)))),
              );
            },
            onAdded: () {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.of(context).popUntil((route) => route.isFirst);
              messenger.showSnackBar(
                const SnackBar(content: Text(S.addedToDiary)),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Warns when some recipe ingredients miss values.
class _RecipePartialNote extends ConsumerWidget {
  const _RecipePartialNote({required this.recipeId});

  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partial = ref.watch(recipeProvider(recipeId)).value?.isPartial;
    if (partial != true) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        S.recipePartial,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductImage(
          barcode: product.barcode,
          imageUrl: product.imageUrl,
          photoPath: product.photoPath,
          size: 96,
          radius: 20,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name ?? S.unnamedProduct,
                style: theme.textTheme.headlineSmall,
              ),
              if (product.brand != null) ...[
                const SizedBox(height: 2),
                Text(
                  product.brand!,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final store in storesFor(product.stores))
                    _StoreTag(store),
                  if (product.isUserProduct)
                    const _Tag(Icons.person_outline_rounded, S.ownBadge),
                  if (product.isRecipe)
                    const _Tag(Icons.soup_kitchen_outlined, S.recipeBadge),
                  if (isRealBarcode(product.barcode))
                    _Tag(Icons.qr_code_2_rounded, product.barcode),
                  if (product.packageQuantity != null)
                    _Tag(
                      product.isRecipe
                          ? Icons.scale_outlined
                          : Icons.inventory_2_outlined,
                      formatAmount(product.packageQuantity, product.unit),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(text, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// Store badge with the store's full name ("Ż Żabka").
class _StoreTag extends StatelessWidget {
  const _StoreTag(this.store);

  final Store store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 3, 8, 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StoreBadge(store, size: 16),
          const SizedBox(width: 6),
          Text(store.name, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = product.nutriments;
    return _SectionCard(
      title: S.per100(product.unit),
      child: Row(
        children: [
          MacroDonut(
            nutriments: n,
            size: 120,
            center: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  n.kcal == null ? '—' : formatInteger(n.kcal!),
                  style: theme.textTheme.headlineSmall,
                ),
                Text(S.kcal, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(child: NutrimentsTable(nutriments: n)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ProductError extends StatelessWidget {
  const _ProductError({
    required this.error,
    required this.onRetry,
    required this.onAddManually,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback onAddManually;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, message, canRetry) = switch (error) {
      NoConnectionException() => (Icons.wifi_off_rounded, S.noConnection, true),
      NotFoundException() => (
        Icons.search_off_rounded,
        S.productNotFound,
        false,
      ),
      _ => (Icons.error_outline_rounded, S.genericError, true),
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            if (canRetry) ...[
              FilledButton(onPressed: onRetry, child: const Text(S.retry)),
              const SizedBox(height: 8),
            ],
            OutlinedButton(
              onPressed: onAddManually,
              child: const Text(S.addManually),
            ),
          ],
        ),
      ),
    );
  }
}
