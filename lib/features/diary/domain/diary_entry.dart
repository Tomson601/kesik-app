import '../../../core/models/json_utils.dart';
import '../../../core/models/nutriments.dart';
import 'meal_type.dart';
import 'nutrition_calc.dart';

/// One food item eaten on a given day.
///
/// Keeps its own copy of the per-100 g values, so later changes to the cached
/// product do not rewrite history.
class DiaryEntry {
  const DiaryEntry({
    this.id,
    this.barcode,
    required this.productName,
    required this.grams,
    required this.mealType,
    required this.date,
    required this.createdAt,
    this.per100 = Nutriments.empty,
  });

  final int? id;
  final String? barcode;
  final String productName;
  final double grams;
  final MealType mealType;

  /// `yyyy-MM-dd`, see `diaryDateKey`.
  final String date;
  final DateTime createdAt;
  final Nutriments per100;

  /// Nutrients for the eaten portion.
  Nutriments get portion => scalePortion(per100, grams);

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as int?,
    barcode: parseNullableString(json['barcode']),
    productName: json['productName'] as String,
    grams: parseNullableDouble(json['grams']) ?? 0,
    mealType: MealType.fromDbValue(json['mealType'] as String),
    date: json['date'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    per100: json['per100'] is Map<String, dynamic>
        ? Nutriments.fromJson(json['per100'] as Map<String, dynamic>)
        : Nutriments.empty,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'barcode': barcode,
    'productName': productName,
    'grams': grams,
    'mealType': mealType.dbValue,
    'date': date,
    'createdAt': createdAt.toIso8601String(),
    'per100': per100.toJson(),
  };

  DiaryEntry copyWith({
    int? id,
    String? barcode,
    String? productName,
    double? grams,
    MealType? mealType,
    String? date,
    DateTime? createdAt,
    Nutriments? per100,
  }) => DiaryEntry(
    id: id ?? this.id,
    barcode: barcode ?? this.barcode,
    productName: productName ?? this.productName,
    grams: grams ?? this.grams,
    mealType: mealType ?? this.mealType,
    date: date ?? this.date,
    createdAt: createdAt ?? this.createdAt,
    per100: per100 ?? this.per100,
  );

  @override
  bool operator ==(Object other) =>
      other is DiaryEntry &&
      other.id == id &&
      other.barcode == barcode &&
      other.productName == productName &&
      other.grams == grams &&
      other.mealType == mealType &&
      other.date == date &&
      other.createdAt == createdAt &&
      other.per100 == per100;

  @override
  int get hashCode => Object.hash(
    id,
    barcode,
    productName,
    grams,
    mealType,
    date,
    createdAt,
    per100,
  );
}
