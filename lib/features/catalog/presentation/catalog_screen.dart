import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../diary/domain/meal_type.dart';
import '../../product/presentation/product_screen.dart';
import '../domain/generic_food.dart';
import '../../stores/presentation/store_badge.dart';
import 'catalog_providers.dart';

/// Browse generic foods and dishes by category ("Katalog potraw").
///
/// With [pickMode] the screen pops with the chosen food's product instead of
/// opening it (used by the planner and recipes).
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({
    super.key,
    this.mealType,
    this.planDate,
    this.initialCategory,
  });

  final MealType? mealType;

  /// When set, the product screen offers adding to the plan on this day.
  final DateTime? planDate;

  final FoodCategory? initialCategory;

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  late FoodCategory? _category = widget.initialCategory;

  void _open(GenericFood food) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProductScreen(
        barcode: food.productId,
        mealType: widget.mealType,
        planDate: widget.planDate,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(genericFoodCatalogProvider).value;
    final foods = ref.watch(catalogFoodsProvider(_category));
    final categories = catalog?.categories ?? const <FoodCategory>[];

    return Scaffold(
      appBar: AppBar(title: Text(S.catalog)),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                for (final category in [null, ...categories])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      avatar: Icon(categoryIcon(category), size: 18),
                      label: Text(
                        category == null
                            ? S.allCategories
                            : S.foodCategory(category),
                      ),
                      selected: _category == category,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (foods) {
              AsyncData(:final value) when value.isEmpty => const Center(
                child: Text(S.noResults),
              ),
              AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => GenericFoodTile(
                  food: value[i],
                  onTap: () => _open(value[i]),
                ),
              ),
              AsyncError() => const Center(child: Text(S.genericError)),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

IconData categoryIcon(FoodCategory? category) => switch (category) {
  null => Icons.apps_rounded,
  FoodCategory.mains => Icons.dinner_dining_outlined,
  FoodCategory.soups => Icons.soup_kitchen_outlined,
  FoodCategory.sides => Icons.rice_bowl_outlined,
  FoodCategory.salads => Icons.eco_outlined,
  FoodCategory.breakfast => Icons.egg_alt_outlined,
  FoodCategory.desserts => Icons.cake_outlined,
  FoodCategory.fastFood => Icons.fastfood_outlined,
  FoodCategory.stations => Icons.local_gas_station_outlined,
  FoodCategory.baked => Icons.bakery_dining_outlined,
  FoodCategory.fruit => Icons.apple_outlined,
  FoodCategory.vegetables => Icons.grass_outlined,
  FoodCategory.meatFish => Icons.set_meal_outlined,
  FoodCategory.dairy => Icons.water_drop_outlined,
  FoodCategory.grains => Icons.grain_outlined,
  FoodCategory.extras => Icons.local_dining_outlined,
};

/// A generic food row: category icon, name, brand, kcal and portion.
class GenericFoodTile extends StatelessWidget {
  const GenericFoodTile({
    super.key,
    required this.food,
    required this.onTap,
    this.trailing,
  });

  final GenericFood food;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final serving = food.serving;
    final subtitle = [
      if (food.brand != null) food.brand!,
      '${formatKcal(food.nutriments.kcal)} / 100 ${food.unit.symbol}',
      if (serving != null) S.portionOf(formatAmount(serving, food.unit)),
    ].join(' · ');
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radius / 1.5),
          ),
          child: Icon(
            categoryIcon(food.category),
            color: scheme.onPrimaryContainer,
          ),
        ),
        title: Text(food.name, style: theme.textTheme.titleMedium),
        subtitle: Row(
          children: [
            if (food.store != null) ...[
              StoreBadges([food.store!], size: 16),
              const SizedBox(width: 2),
            ],
            Expanded(child: Text(subtitle)),
          ],
        ),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
