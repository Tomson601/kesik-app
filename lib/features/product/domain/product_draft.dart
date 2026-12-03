import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/models/product.dart';
import '../../../core/models/product_source.dart';
import '../../scanner/domain/barcode.dart';

/// Fields of the product form.
enum ProductField {
  name,
  barcode,
  kcal,
  protein,
  fat,
  carbs,
  servingQuantity,
  packageQuantity,
}

/// Why a field is invalid. Mapped to Polish messages in the UI.
enum ProductFieldError {
  required,
  invalidBarcode,
  notANumber,
  outOfRange,
  macrosOver100,
}

/// Upper limits of the form values (per 100 g / ml).
abstract final class ProductLimits {
  /// Pure fat has ~900 kcal per 100 g.
  static const kcal = 900.0;
  static const macro = 100.0;
  static const quantity = 10000.0;

  /// Slack for rounding on labels when summing macros.
  static const macroSumTolerance = 2.0;
}

/// Raw text of the product form, validated and turned into a [Product].
class ProductDraft {
  const ProductDraft({
    this.name = '',
    this.brand = '',
    this.barcode = '',
    this.unit = NutritionUnit.grams,
    this.kcal = '',
    this.protein = '',
    this.fat = '',
    this.carbs = '',
    this.servingQuantity = '',
    this.packageQuantity = '',
  });

  /// Pre-fills the form from an existing product.
  factory ProductDraft.fromProduct(Product p) => ProductDraft(
    name: p.name ?? '',
    brand: p.brand ?? '',
    barcode: isRealBarcode(p.barcode) ? p.barcode : '',
    unit: p.unit,
    kcal: _text(p.nutriments.kcal),
    protein: _text(p.nutriments.protein),
    fat: _text(p.nutriments.fat),
    carbs: _text(p.nutriments.carbs),
    servingQuantity: _text(p.servingQuantity),
    packageQuantity: _text(p.packageQuantity),
  );

  final String name;
  final String brand;
  final String barcode;
  final NutritionUnit unit;
  final String kcal;
  final String protein;
  final String fat;
  final String carbs;
  final String servingQuantity;
  final String packageQuantity;

  /// Errors by field; empty when the draft is valid.
  Map<ProductField, ProductFieldError> validate() {
    final errors = <ProductField, ProductFieldError>{};
    if (name.trim().isEmpty) {
      errors[ProductField.name] = ProductFieldError.required;
    }
    if (barcode.trim().isNotEmpty && normalizeBarcode(barcode) == null) {
      errors[ProductField.barcode] = ProductFieldError.invalidBarcode;
    }

    void check(
      ProductField field,
      String text,
      double max, {
      bool req = false,
    }) {
      final error = _numberError(text, max, required: req);
      if (error != null) errors[field] = error;
    }

    check(ProductField.kcal, kcal, ProductLimits.kcal, req: true);
    check(ProductField.protein, protein, ProductLimits.macro);
    check(ProductField.fat, fat, ProductLimits.macro);
    check(ProductField.carbs, carbs, ProductLimits.macro);
    check(
      ProductField.servingQuantity,
      servingQuantity,
      ProductLimits.quantity,
    );
    check(
      ProductField.packageQuantity,
      packageQuantity,
      ProductLimits.quantity,
    );

    // 100 g cannot hold more than 100 g of nutrients (liquids may be denser,
    // e.g. oil, so the check is for grams only).
    final macros = [protein, fat, carbs].map(parseNullableDouble).nonNulls;
    if (unit == NutritionUnit.grams &&
        !errors.containsKey(ProductField.carbs) &&
        macros.fold(0.0, (a, b) => a + b) >
            ProductLimits.macro + ProductLimits.macroSumTolerance) {
      errors[ProductField.carbs] = ProductFieldError.macrosOver100;
    }
    return errors;
  }

  bool get isValid => validate().isEmpty;

  /// The product to save. [id] is kept when editing; otherwise the barcode
  /// is used, or a generated id when there is none.
  Product toProduct({String? id, DateTime? now}) {
    assert(isValid, 'toProduct on an invalid draft');
    return Product(
      barcode:
          id ??
          normalizeBarcode(barcode) ??
          newUserProductId(now ?? DateTime.now()),
      name: name.trim(),
      brand: brand.trim().isEmpty ? null : brand.trim(),
      unit: unit,
      nutriments: Nutriments(
        kcal: parseNullableDouble(kcal),
        protein: parseNullableDouble(protein),
        fat: parseNullableDouble(fat),
        carbs: parseNullableDouble(carbs),
      ),
      servingQuantity: _positive(servingQuantity),
      packageQuantity: _positive(packageQuantity),
      source: ProductSource.user,
    );
  }

  static ProductFieldError? _numberError(
    String text,
    double max, {
    required bool required,
  }) {
    if (text.trim().isEmpty) {
      return required ? ProductFieldError.required : null;
    }
    final value = parseNullableDouble(text);
    if (value == null) return ProductFieldError.notANumber;
    if (value < 0 || value > max) return ProductFieldError.outOfRange;
    return null;
  }

  static double? _positive(String text) {
    final value = parseNullableDouble(text);
    return value == null || value <= 0 ? null : value;
  }

  static String _text(double? v) {
    if (v == null) return '';
    final rounded = (v * 100).round() / 100;
    final s = rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toString();
    return s.replaceAll('.', ',');
  }
}
