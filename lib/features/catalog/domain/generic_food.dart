import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';

/// Group of generic foods in the catalog, in display order.
enum FoodCategory {
  mains('mains'),
  soups('soups'),
  sides('sides'),
  salads('salads'),
  breakfast('breakfast'),
  desserts('desserts'),
  fastFood('fast_food'),
  baked('baked'),
  fruit('fruit'),
  vegetables('vegetables'),
  meatFish('meat_fish'),
  dairy('dairy'),
  grains('grains'),
  extras('extras');

  const FoodCategory(this.key);

  /// Key used in assets/db/generic_foods.json.
  final String key;

  static FoodCategory fromKey(String? key) =>
      values.firstWhere((c) => c.key == key, orElse: () => extras);
}

/// Prefix of product ids of generic foods, e.g. `g:pierogi`.
const genericProductIdPrefix = 'g:';

bool isGenericProductId(String id) => id.startsWith(genericProductIdPrefix);

/// A food or dish without a barcode (USDA-based values or a fast-food
/// chain's own table). Values are per 100 g / 100 ml.
class GenericFood {
  const GenericFood({
    required this.id,
    required this.name,
    required this.category,
    this.brand,
    this.nutriments = Nutriments.empty,
    this.unit = NutritionUnit.grams,
    this.serving,
    this.labels = const [],
    this.source = 'usda',
  });

  final String id;
  final String name;
  final String? brand;
  final FoodCategory category;
  final Nutriments nutriments;
  final NutritionUnit unit;

  /// A typical portion in [unit].
  final double? serving;

  /// Classes of the dish recognition model that mean this food.
  final List<String> labels;

  /// Key of the data source (see [GenericFoodCatalog.sources]).
  final String source;

  String get productId => '$genericProductIdPrefix$id';

  Product toProduct() => Product(
    barcode: productId,
    name: name,
    brand: brand,
    nutriments: nutriments,
    unit: unit,
    servingQuantity: serving,
    source: ProductSource.generic,
  );

  factory GenericFood.fromJson(Map<String, dynamic> json) => GenericFood(
    id: json['id'] as String,
    name: json['name'] as String,
    brand: parseNullableString(json['brand']),
    category: FoodCategory.fromKey(json['category'] as String?),
    nutriments: Nutriments.fromJson(json),
    unit: NutritionUnit.fromSymbol(json['unit'] as String?),
    serving: parseNullableDouble(json['serving']),
    labels: [for (final l in json['labels'] as List? ?? const []) l as String],
    source: json['source'] as String? ?? 'usda',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'category': category.key,
    ...nutriments.toJson(),
    'unit': unit.symbol,
    'serving': serving,
    'labels': labels,
    'source': source,
  };

  GenericFood copyWith({
    String? name,
    String? brand,
    FoodCategory? category,
    Nutriments? nutriments,
    NutritionUnit? unit,
    double? serving,
    List<String>? labels,
    String? source,
  }) => GenericFood(
    id: id,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    category: category ?? this.category,
    nutriments: nutriments ?? this.nutriments,
    unit: unit ?? this.unit,
    serving: serving ?? this.serving,
    labels: labels ?? this.labels,
    source: source ?? this.source,
  );

  @override
  bool operator ==(Object other) => other is GenericFood && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'GenericFood($id)';
}
