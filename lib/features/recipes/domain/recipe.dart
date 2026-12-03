import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../diary/domain/nutrition_calc.dart';

/// One ingredient of a recipe, with a copy of its values per 100 g / ml, so
/// the recipe keeps working when the product is changed or deleted.
class RecipeItem {
  const RecipeItem({
    this.barcode,
    required this.name,
    required this.amount,
    this.unit = NutritionUnit.grams,
    this.per100 = Nutriments.empty,
  });

  factory RecipeItem.fromProduct(Product product, double amount) => RecipeItem(
    barcode: product.barcode,
    name: product.name ?? '',
    amount: amount,
    unit: product.unit,
    per100: product.nutriments,
  );

  /// Product id the ingredient was taken from (informational).
  final String? barcode;
  final String name;

  /// Amount used in the recipe, in [unit].
  final double amount;
  final NutritionUnit unit;
  final Nutriments per100;

  /// Values of the whole [amount].
  Nutriments get portion => scalePortion(per100, amount);

  factory RecipeItem.fromJson(Map<String, dynamic> json) => RecipeItem(
    barcode: parseNullableString(json['barcode']),
    name: json['name'] as String? ?? '',
    amount: parseNullableDouble(json['amount']) ?? 0,
    unit: NutritionUnit.fromSymbol(json['unit'] as String?),
    per100: json['per100'] is Map<String, dynamic>
        ? Nutriments.fromJson(json['per100'] as Map<String, dynamic>)
        : Nutriments.empty,
  );

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'amount': amount,
    'unit': unit.symbol,
    'per100': per100.toJson(),
  };

  RecipeItem copyWith({
    String? barcode,
    String? name,
    double? amount,
    NutritionUnit? unit,
    Nutriments? per100,
  }) => RecipeItem(
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    unit: unit ?? this.unit,
    per100: per100 ?? this.per100,
  );

  @override
  bool operator ==(Object other) =>
      other is RecipeItem &&
      other.barcode == barcode &&
      other.name == name &&
      other.amount == amount &&
      other.unit == unit &&
      other.per100 == per100;

  @override
  int get hashCode => Object.hash(barcode, name, amount, unit, per100);

  @override
  String toString() => 'RecipeItem($name, $amount ${unit.symbol})';
}

/// A dish cooked by the user. Values per 100 g of the finished dish are the
/// sum over ingredients divided by the weight after cooking.
///
/// Millilitres are counted as grams in weights (close enough for water,
/// milk or stock; oil is ~8% lighter).
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    this.items = const [],
    this.cookedWeight,
    this.servings,
    this.photoPath,
  });

  final String id;
  final String name;
  final List<RecipeItem> items;

  /// Weight of the finished dish (after cooking); null = sum of ingredients.
  final double? cookedWeight;

  /// How many servings the dish is split into; null = not set.
  final double? servings;

  /// The user's photo of the dish (file in app storage).
  final String? photoPath;

  /// Sum of ingredient amounts.
  double get rawWeight => items.fold(0, (sum, i) => sum + i.amount);

  /// Weight used to compute values per 100 g.
  double get finalWeight => cookedWeight ?? rawWeight;

  /// One serving in grams, when [servings] is set.
  double? get servingWeight {
    final s = servings;
    if (s == null || s <= 0 || finalWeight <= 0) return null;
    return finalWeight / s;
  }

  /// Values of the whole dish.
  NutritionSummary get total {
    final portions = items.map((i) => i.portion).toList();
    return NutritionSummary(
      kcal: MacroTotal.sum(portions.map((p) => p.kcal)),
      protein: MacroTotal.sum(portions.map((p) => p.protein)),
      fat: MacroTotal.sum(portions.map((p) => p.fat)),
      carbs: MacroTotal.sum(portions.map((p) => p.carbs)),
    );
  }

  /// Some ingredients miss some values, so sums are lower bounds.
  bool get isPartial => total.isPartial;

  /// Values per 100 g of the finished dish.
  Nutriments get per100 {
    final weight = finalWeight;
    if (items.isEmpty || weight <= 0) return Nutriments.empty;
    final t = total;
    double? per(MacroTotal m) =>
        m.value == null ? null : m.value! * 100 / weight;
    return Nutriments(
      kcal: per(t.kcal),
      protein: per(t.protein),
      fat: per(t.fat),
      carbs: per(t.carbs),
    );
  }

  /// The product row used by search and the diary.
  Product toProduct() => Product(
    barcode: id,
    name: name,
    ingredients: items.isEmpty
        ? null
        : items
              .map((i) => '${i.name} ${formatAmount(i.amount, i.unit)}')
              .join(', '),
    nutriments: per100,
    servingQuantity: servingWeight,
    packageQuantity: finalWeight > 0 ? finalWeight : null,
    source: ProductSource.recipe,
    photoPath: photoPath,
  );

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    items: [
      for (final item in json['items'] as List? ?? const [])
        RecipeItem.fromJson(item as Map<String, dynamic>),
    ],
    cookedWeight: parseNullableDouble(json['cookedWeight']),
    servings: parseNullableDouble(json['servings']),
    photoPath: parseNullableString(json['photoPath']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((i) => i.toJson()).toList(),
    'cookedWeight': cookedWeight,
    'servings': servings,
    'photoPath': photoPath,
  };

  /// [cookedWeight] and [servings] can be cleared with the `clear*` flags.
  Recipe copyWith({
    String? id,
    String? name,
    List<RecipeItem>? items,
    double? cookedWeight,
    bool clearCookedWeight = false,
    double? servings,
    bool clearServings = false,
    String? photoPath,
    bool clearPhoto = false,
  }) => Recipe(
    id: id ?? this.id,
    name: name ?? this.name,
    items: items ?? this.items,
    cookedWeight: clearCookedWeight ? null : cookedWeight ?? this.cookedWeight,
    servings: clearServings ? null : servings ?? this.servings,
    photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
  );

  @override
  bool operator ==(Object other) =>
      other is Recipe &&
      other.id == id &&
      other.name == name &&
      _listEquals(other.items, items) &&
      other.cookedWeight == cookedWeight &&
      other.servings == servings &&
      other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    Object.hashAll(items),
    cookedWeight,
    servings,
    photoPath,
  );

  @override
  String toString() => 'Recipe($id, $name, ${items.length} items)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Limits of the recipe form.
abstract final class RecipeLimits {
  static const weight = 50000.0;
  static const servings = 100.0;
  static const itemAmount = 20000.0;
}
