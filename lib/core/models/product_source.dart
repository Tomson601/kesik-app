/// Where a product comes from.
enum ProductSource {
  /// Open Food Facts (API cache or the bundled database).
  off,

  /// Created or corrected by the user. Never overwritten by API data.
  user,

  /// A dish cooked by the user, computed from its ingredients.
  recipe,

  /// A generic food or dish without a barcode (bundled catalog: USDA
  /// values or a fast-food chain's table). Never stored in the cache.
  generic;

  static ProductSource fromName(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => off);
}

/// Prefix of ids given to user products that have no barcode.
const userProductIdPrefix = 'u';

/// A new id for a user product without a barcode, e.g. `u1764720000000`.
String newUserProductId(DateTime now) =>
    '$userProductIdPrefix${now.microsecondsSinceEpoch}';

/// Prefix of recipe ids.
const recipeIdPrefix = 'r';

/// A new recipe id, e.g. `r1764720000000000`.
String newRecipeId(DateTime now) =>
    '$recipeIdPrefix${now.microsecondsSinceEpoch}';

/// Whether [id] is a real barcode (digits only), not a generated id.
bool isRealBarcode(String id) => RegExp(r'^\d+$').hasMatch(id);
