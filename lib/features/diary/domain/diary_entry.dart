import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import 'meal_type.dart';
import 'nutrition_calc.dart';

/// One food item eaten on a given day.
///
/// Keeps its own copy of the per-100 values, so later changes to the cached
/// product do not rewrite history.
class DiaryEntry {
  const DiaryEntry({
    this.id,
    this.barcode,
    required this.productName,
    required this.amount,
    this.unit = NutritionUnit.grams,
    required this.mealType,
    required this.date,
    required this.createdAt,
    this.per100 = Nutriments.empty,
    this.stores = const [],
  });

  final int? id;
  final String? barcode;
  final String productName;

  /// Eaten amount in [unit] (grams or milliliters).
  final double amount;
  final NutritionUnit unit;
  final MealType mealType;

  /// `yyyy-MM-dd`, see `diaryDateKey`.
  final String date;
  final DateTime createdAt;
  final Nutriments per100;

  /// Store ids of the product (badges), copied when the entry is added.
  final List<String> stores;

  /// Nutrients for the eaten portion.
  Nutriments get portion => scalePortion(per100, amount);

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as int?,
    barcode: parseNullableString(json['barcode']),
    productName: json['productName'] as String,
    amount: parseNullableDouble(json['amount']) ?? 0,
    unit: NutritionUnit.fromSymbol(json['unit'] as String?),
    mealType: MealType.fromDbValue(json['mealType'] as String),
    date: json['date'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    per100: json['per100'] is Map<String, dynamic>
        ? Nutriments.fromJson(json['per100'] as Map<String, dynamic>)
        : Nutriments.empty,
    stores: [
      for (final id in json['stores'] as List? ?? const []) id as String,
    ],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'barcode': barcode,
    'productName': productName,
    'amount': amount,
    'unit': unit.symbol,
    'mealType': mealType.dbValue,
    'date': date,
    'createdAt': createdAt.toIso8601String(),
    'per100': per100.toJson(),
    'stores': stores,
  };

  DiaryEntry copyWith({
    int? id,
    String? barcode,
    String? productName,
    double? amount,
    NutritionUnit? unit,
    MealType? mealType,
    String? date,
    DateTime? createdAt,
    Nutriments? per100,
    List<String>? stores,
  }) => DiaryEntry(
    id: id ?? this.id,
    barcode: barcode ?? this.barcode,
    productName: productName ?? this.productName,
    amount: amount ?? this.amount,
    unit: unit ?? this.unit,
    mealType: mealType ?? this.mealType,
    date: date ?? this.date,
    createdAt: createdAt ?? this.createdAt,
    per100: per100 ?? this.per100,
    stores: stores ?? this.stores,
  );

  @override
  bool operator ==(Object other) =>
      other is DiaryEntry &&
      other.id == id &&
      other.barcode == barcode &&
      other.productName == productName &&
      other.amount == amount &&
      other.unit == unit &&
      other.mealType == mealType &&
      other.date == date &&
      other.createdAt == createdAt &&
      other.per100 == per100 &&
      other.stores.join(',') == stores.join(',');

  @override
  int get hashCode => Object.hash(
    id,
    barcode,
    productName,
    amount,
    unit,
    mealType,
    date,
    createdAt,
    per100,
    stores.join(','),
  );
}
