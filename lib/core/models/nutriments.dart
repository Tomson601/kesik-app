import 'json_utils.dart';

/// Nutritional values per 100 g / 100 ml. Any value may be unknown (null).
class Nutriments {
  const Nutriments({this.kcal, this.protein, this.fat, this.carbs});

  static const empty = Nutriments();

  final double? kcal;
  final double? protein;
  final double? fat;
  final double? carbs;

  bool get isEmpty =>
      kcal == null && protein == null && fat == null && carbs == null;

  factory Nutriments.fromJson(Map<String, dynamic> json) => Nutriments(
    kcal: parseNullableDouble(json['kcal']),
    protein: parseNullableDouble(json['protein']),
    fat: parseNullableDouble(json['fat']),
    carbs: parseNullableDouble(json['carbs']),
  );

  Map<String, dynamic> toJson() => {
    'kcal': kcal,
    'protein': protein,
    'fat': fat,
    'carbs': carbs,
  };

  Nutriments copyWith({
    double? kcal,
    double? protein,
    double? fat,
    double? carbs,
  }) => Nutriments(
    kcal: kcal ?? this.kcal,
    protein: protein ?? this.protein,
    fat: fat ?? this.fat,
    carbs: carbs ?? this.carbs,
  );

  @override
  bool operator ==(Object other) =>
      other is Nutriments &&
      other.kcal == kcal &&
      other.protein == protein &&
      other.fat == fat &&
      other.carbs == carbs;

  @override
  int get hashCode => Object.hash(kcal, protein, fat, carbs);

  @override
  String toString() =>
      'Nutriments(kcal: $kcal, protein: $protein, fat: $fat, carbs: $carbs)';
}
