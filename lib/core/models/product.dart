import 'json_utils.dart';
import 'nutriments.dart';

/// A food product. [nutriments] are always per 100 g / 100 ml.
class Product {
  const Product({
    required this.barcode,
    this.name,
    this.brand,
    this.ingredients,
    this.imageUrl,
    this.nutriments = Nutriments.empty,
  });

  final String barcode;
  final String? name;
  final String? brand;
  final String? ingredients;
  final String? imageUrl;
  final Nutriments nutriments;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    barcode: json['barcode'] as String,
    name: parseNullableString(json['name']),
    brand: parseNullableString(json['brand']),
    ingredients: parseNullableString(json['ingredients']),
    imageUrl: parseNullableString(json['imageUrl']),
    nutriments: json['nutriments'] is Map<String, dynamic>
        ? Nutriments.fromJson(json['nutriments'] as Map<String, dynamic>)
        : Nutriments.empty,
  );

  Map<String, dynamic> toJson() => {
    'barcode': barcode,
    'name': name,
    'brand': brand,
    'ingredients': ingredients,
    'imageUrl': imageUrl,
    'nutriments': nutriments.toJson(),
  };

  Product copyWith({
    String? barcode,
    String? name,
    String? brand,
    String? ingredients,
    String? imageUrl,
    Nutriments? nutriments,
  }) => Product(
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand ?? this.brand,
    ingredients: ingredients ?? this.ingredients,
    imageUrl: imageUrl ?? this.imageUrl,
    nutriments: nutriments ?? this.nutriments,
  );

  @override
  bool operator ==(Object other) =>
      other is Product &&
      other.barcode == barcode &&
      other.name == name &&
      other.brand == brand &&
      other.ingredients == ingredients &&
      other.imageUrl == imageUrl &&
      other.nutriments == nutriments;

  @override
  int get hashCode =>
      Object.hash(barcode, name, brand, ingredients, imageUrl, nutriments);

  @override
  String toString() => 'Product($barcode, $name)';
}
