import 'json_utils.dart';
import 'nutriments.dart';
import 'nutrition_unit.dart';
import 'product_source.dart';

/// A food product. [nutriments] are always per 100 [unit] (100 g / 100 ml).
class Product {
  const Product({
    required this.barcode,
    this.name,
    this.brand,
    this.ingredients,
    this.imageUrl,
    this.nutriments = Nutriments.empty,
    this.unit = NutritionUnit.grams,
    this.packageQuantity,
    this.servingQuantity,
    this.source = ProductSource.off,
    this.photoPath,
  });

  final String barcode;
  final String? name;
  final String? brand;
  final String? ingredients;
  final String? imageUrl;
  final Nutriments nutriments;
  final NutritionUnit unit;

  /// Whole package size in [unit], e.g. 500 for a 500 ml can.
  final double? packageQuantity;

  /// One serving in [unit], as declared by the producer.
  final double? servingQuantity;

  final ProductSource source;

  /// The user's own photo (file in app storage), for user products and
  /// recipes.
  final String? photoPath;

  bool get isUserProduct => source == ProductSource.user;

  bool get isRecipe => source == ProductSource.recipe;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    barcode: json['barcode'] as String,
    name: parseNullableString(json['name']),
    brand: parseNullableString(json['brand']),
    ingredients: parseNullableString(json['ingredients']),
    imageUrl: parseNullableString(json['imageUrl']),
    nutriments: json['nutriments'] is Map<String, dynamic>
        ? Nutriments.fromJson(json['nutriments'] as Map<String, dynamic>)
        : Nutriments.empty,
    unit: NutritionUnit.fromSymbol(json['unit'] as String?),
    packageQuantity: parseNullableDouble(json['packageQuantity']),
    servingQuantity: parseNullableDouble(json['servingQuantity']),
    source: ProductSource.fromName(json['source'] as String?),
    photoPath: parseNullableString(json['photoPath']),
  );

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'ingredients': ingredients,
    'imageUrl': imageUrl,
    'nutriments': nutriments.toJson(),
    'unit': unit.symbol,
    'packageQuantity': packageQuantity,
    'servingQuantity': servingQuantity,
    'source': source.name,
    'photoPath': photoPath,
  };

  Product copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? ingredients,
    String? imageUrl,
    Nutriments? nutriments,
    NutritionUnit? unit,
    double? packageQuantity,
    double? servingQuantity,
    ProductSource? source,
    String? photoPath,
    bool clearPhoto = false,
  }) => Product(
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    ingredients: ingredients ?? this.ingredients,
    imageUrl: imageUrl ?? this.imageUrl,
    nutriments: nutriments ?? this.nutriments,
    unit: unit ?? this.unit,
    packageQuantity: packageQuantity ?? this.packageQuantity,
    servingQuantity: servingQuantity ?? this.servingQuantity,
    source: source ?? this.source,
    photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
  );

  @override
  bool operator ==(Object other) =>
      other is Product &&
      other.barcode == barcode &&
      other.name == name &&
      other.brand == brand &&
      other.ingredients == ingredients &&
      other.imageUrl == imageUrl &&
      other.nutriments == nutriments &&
      other.unit == unit &&
      other.packageQuantity == packageQuantity &&
      other.servingQuantity == servingQuantity &&
      other.source == source &&
      other.photoPath == photoPath;

  @override
  int get hashCode => Object.hash(
    barcode,
    name,
    brand,
    ingredients,
    imageUrl,
    nutriments,
    unit,
    packageQuantity,
    servingQuantity,
    source,
    photoPath,
  );

  @override
  String toString() => 'Product($barcode, $name)';
}
