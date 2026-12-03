import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../../core/photos/photo_store.dart';
import '../../../core/strings.dart';
import '../../../core/widgets/photo_field.dart';
import '../../diary/domain/nutrition_calc.dart';
import '../../diary/domain/quick_portions.dart';
import '../../product/domain/product_draft.dart';
import '../../search/presentation/search_screen.dart';
import '../domain/recipe.dart';
import 'ingredient_amount_dialog.dart';
import 'recipe_providers.dart';

/// Creates or edits a recipe. Pops with the saved [Recipe], with [deleted]
/// after deleting, or with null when the user went back.
class RecipeEditorScreen extends ConsumerStatefulWidget {
  const RecipeEditorScreen({super.key, this.initial});

  static const deleted = #deleted;

  final Recipe? initial;

  @override
  ConsumerState<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends ConsumerState<RecipeEditorScreen> {
  late final _id = widget.initial?.id ?? newRecipeId(DateTime.now());
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _cookedWeight = TextEditingController(
    text: _numberText(widget.initial?.cookedWeight),
  );
  late final _servings = TextEditingController(
    text: _numberText(widget.initial?.servings),
  );
  late final List<RecipeItem> _items = [...?widget.initial?.items];
  late String? _photoPath = widget.initial?.photoPath;

  bool _submitted = false;
  bool _saving = false;

  static String _numberText(double? v) => v == null ? '' : formatNumber(v);

  /// Null when the text is not a valid optional number in (0, max].
  static (double?, bool) _optional(String text, double max) {
    if (text.trim().isEmpty) return (null, true);
    final value = parseNullableDouble(text);
    if (value == null || value <= 0 || value > max) return (null, false);
    return (value, true);
  }

  Recipe get _recipe => Recipe(
    id: _id,
    name: _name.text.trim(),
    items: List.unmodifiable(_items),
    cookedWeight: _optional(_cookedWeight.text, RecipeLimits.weight).$1,
    servings: _optional(_servings.text, RecipeLimits.servings).$1,
    photoPath: _photoPath,
  );

  bool get _cookedWeightValid =>
      _optional(_cookedWeight.text, RecipeLimits.weight).$2;
  bool get _servingsValid =>
      _optional(_servings.text, RecipeLimits.servings).$2;

  bool get _isValid =>
      _name.text.trim().isNotEmpty &&
      _items.isNotEmpty &&
      _cookedWeightValid &&
      _servingsValid;

  @override
  void dispose() {
    _name.dispose();
    _cookedWeight.dispose();
    _servings.dispose();
    super.dispose();
  }

  Future<void> _addIngredient() async {
    final product = await Navigator.of(context).push<Product>(
      MaterialPageRoute(builder: (_) => const SearchScreen(pickMode: true)),
    );
    if (product == null || !mounted || product.barcode == _id) return;
    final amount = await showIngredientAmountDialog(
      context,
      name: product.name ?? S.unnamedProduct,
      unit: product.unit,
      portions: quickPortionsFor(product),
    );
    if (amount == null || !mounted) return;
    setState(() => _items.add(RecipeItem.fromProduct(product, amount)));
  }

  Future<void> _editIngredient(int index) async {
    final item = _items[index];
    final amount = await showIngredientAmountDialog(
      context,
      name: item.name,
      unit: item.unit,
      initial: item.amount,
    );
    if (amount == null || !mounted) return;
    setState(() => _items[index] = item.copyWith(amount: amount));
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_isValid || _saving) return;
    setState(() => _saving = true);
    final recipe = _recipe;
    try {
      await ref.read(recipeControllerProvider).save(recipe);
      final oldPhoto = widget.initial?.photoPath;
      if (oldPhoto != _photoPath) {
        await ref.read(photoStoreProvider).delete(oldPhoto);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.recipeSaved)));
      Navigator.of(context).pop(recipe);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }

  Future<void> _delete() async {
    final recipe = widget.initial!;
    if (!await confirmDeleteRecipe(context, recipe) || !mounted) return;
    await ref.read(recipeControllerProvider).delete(recipe.id);
    await ref.read(photoStoreProvider).delete(recipe.photoPath);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(S.recipeDeleted)));
    Navigator.of(context).pop(RecipeEditorScreen.deleted);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recipe = _recipe;
    final numberFormatters = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? S.newRecipe : S.editRecipe),
        actions: [
          if (widget.initial != null)
            IconButton(
              tooltip: S.deleteRecipe,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(
              children: [
                PhotoField(
                  path: _photoPath,
                  onChanged: (path) => setState(() => _photoPath = path),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: S.recipeNameField,
                    errorText: _submitted && _name.text.trim().isEmpty
                        ? S.fieldError(ProductFieldError.required)
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              title: S.recipeIngredients,
              children: [
                if (_items.isEmpty)
                  Text(
                    S.noIngredients,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _submitted
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                for (var i = 0; i < _items.length; i++)
                  _IngredientTile(
                    item: _items[i],
                    onTap: () => _editIngredient(i),
                    onRemove: () => setState(() => _items.removeAt(i)),
                  ),
                OutlinedButton.icon(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(S.addIngredient),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _Section(
              children: [
                TextField(
                  controller: _cookedWeight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: numberFormatters,
                  decoration: InputDecoration(
                    labelText: S.cookedWeightField,
                    suffixText: 'g',
                    helperText: S.cookedWeightHint(
                      formatAmount(recipe.rawWeight, NutritionUnit.grams),
                    ),
                    helperMaxLines: 2,
                    errorText: _cookedWeightValid
                        ? null
                        : S.invalidRecipeNumber(RecipeLimits.weight.toInt()),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                TextField(
                  controller: _servings,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: numberFormatters,
                  decoration: InputDecoration(
                    labelText: S.servingsField,
                    errorText: _servingsValid
                        ? null
                        : S.invalidRecipeNumber(RecipeLimits.servings.toInt()),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
            if (_items.isNotEmpty) ...[
              const SizedBox(height: 16),
              _Section(
                title: S.recipeValues,
                children: [RecipeValuesTable(recipe: recipe)],
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check_rounded),
              label: const Text(S.save),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before deleting a recipe.
Future<bool> confirmDeleteRecipe(BuildContext context, Recipe recipe) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(S.deleteRecipe),
      content: Text(S.deleteRecipeConfirm(recipe.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(S.delete),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Kcal and macros per 100 g, per serving (when set) and for the whole dish.
class RecipeValuesTable extends StatelessWidget {
  const RecipeValuesTable({super.key, required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final per100 = recipe.per100;
    final serving = recipe.servingWeight;
    final total = recipe.total;
    final whole = Nutriments(
      kcal: total.kcal.value,
      protein: total.protein.value,
      fat: total.fat.value,
      carbs: total.carbs.value,
    );
    final columns = <(String, Nutriments)>[
      (S.per100g, per100),
      if (serving != null)
        (
          '${S.perServing}\n${formatAmount(serving, NutritionUnit.grams)}',
          scalePortion(per100, serving),
        ),
      (
        '${S.wholeDish}\n${formatAmount(recipe.finalWeight, NutritionUnit.grams)}',
        whole,
      ),
    ];
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    TableRow row(String label, String Function(Nutriments n) value) => TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        for (final (_, n) in columns)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              value(n),
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium,
            ),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Table(
          columnWidths: const {0: FlexColumnWidth(1.3)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              children: [
                const SizedBox.shrink(),
                for (final (label, _) in columns)
                  Text(label, textAlign: TextAlign.end, style: muted),
              ],
            ),
            row(S.energy, (n) => formatKcal(n.kcal)),
            row(S.protein, (n) => formatGrams(n.protein)),
            row(S.fat, (n) => formatGrams(n.fat)),
            row(S.carbs, (n) => formatGrams(n.carbs)),
          ],
        ),
        if (recipe.isPartial) ...[
          const SizedBox(height: 8),
          Text(S.recipePartial, style: muted),
        ],
      ],
    );
  }
}

class _IngredientTile extends StatelessWidget {
  const _IngredientTile({
    required this.item,
    required this.onTap,
    required this.onRemove,
  });

  final RecipeItem item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name.isEmpty ? S.unnamedProduct : item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge,
                ),
                Text(
                  '${formatAmount(item.amount, item.unit)} · '
                  '${formatKcal(item.portion.kcal)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: S.removeIngredient,
            icon: const Icon(Icons.close_rounded),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
            ],
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
