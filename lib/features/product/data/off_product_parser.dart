import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/product.dart';

const _kjPerKcal = 4.184;

/// Converts an Open Food Facts API v2 product response into a [Product].
///
/// Returns null when the response says the product was not found.
/// Missing or invalid nutrient values become null (never 0).
Product? parseOffProductResponse(
  Map<String, dynamic> json, {
  required String barcode,
}) {
  final status = json['status'];
  if (status != 1 && status != '1') return null;
  final product = json['product'];
  if (product is! Map<String, dynamic>) return null;

  return Product(
    barcode: parseNullableString(json['code']) ?? barcode,
    name:
        parseNullableString(product['product_name_pl']) ??
        parseNullableString(product['product_name']),
    brand: _firstBrand(product['brands']),
    ingredients:
        parseNullableString(product['ingredients_text_pl']) ??
        parseNullableString(product['ingredients_text']),
    imageUrl: parseNullableString(product['image_front_small_url']),
    nutriments: parseOffNutriments(product['nutriments']),
  );
}

/// Reads per-100 g values from the OFF `nutriments` object.
Nutriments parseOffNutriments(Object? raw) {
  if (raw is! Map<String, dynamic>) return Nutriments.empty;

  var kcal = _nonNegative(raw['energy-kcal_100g']);
  if (kcal == null) {
    // `energy_100g` is expressed in kJ in OFF.
    final kj =
        _nonNegative(raw['energy-kj_100g']) ?? _nonNegative(raw['energy_100g']);
    if (kj != null) kcal = kj / _kjPerKcal;
  }

  return Nutriments(
    kcal: kcal,
    protein: _nonNegative(raw['proteins_100g']),
    fat: _nonNegative(raw['fat_100g']),
    carbs: _nonNegative(raw['carbohydrates_100g']),
  );
}

double? _nonNegative(Object? value) {
  final parsed = parseNullableDouble(value);
  return (parsed == null || parsed < 0) ? null : parsed;
}

/// OFF returns brands as a comma separated list ("Brand A, Brand B").
String? _firstBrand(Object? raw) {
  final brands = parseNullableString(raw);
  if (brands == null) return null;
  return parseNullableString(brands.split(',').first);
}
