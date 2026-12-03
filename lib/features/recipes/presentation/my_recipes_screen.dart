import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/strings.dart';
import '../../product/presentation/product_image.dart';
import '../../product/presentation/product_screen.dart';
import '../domain/recipe.dart';
import 'recipe_editor_screen.dart';
import 'recipe_providers.dart';

/// The user's recipes ("Moje dania").
class MyRecipesScreen extends ConsumerWidget {
  const MyRecipesScreen({super.key});

  static Future<Object?> openEditor(BuildContext context, {Recipe? initial}) =>
      Navigator.of(context).push<Object?>(
        MaterialPageRoute(builder: (_) => RecipeEditorScreen(initial: initial)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final recipes = ref.watch(recipesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(S.myRecipes)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openEditor(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text(S.newRecipe),
      ),
      body: switch (recipes) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.soup_kitchen_outlined,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  S.myRecipesEmpty,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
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
                    _RecipeTile(recipe: value[i]),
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

class _RecipeTile extends StatelessWidget {
  const _RecipeTile({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final serving = recipe.servingWeight;
    final details = [
      '${formatKcal(recipe.per100.kcal)} / ${S.per100g}',
      if (serving != null)
        '${S.perServing.toLowerCase()} '
            '${formatAmount(serving, NutritionUnit.grams)}',
      S.ingredientsCount(recipe.items.length),
    ].join(' · ');
    return ListTile(
      leading: recipe.photoPath != null
          ? ProductImage(barcode: recipe.id, photoPath: recipe.photoPath)
          : Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.soup_kitchen_outlined,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
      title: Text(recipe.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(details),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductScreen(barcode: recipe.id),
        ),
      ),
      trailing: IconButton(
        tooltip: S.edit,
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => MyRecipesScreen.openEditor(context, initial: recipe),
      ),
    );
  }
}
