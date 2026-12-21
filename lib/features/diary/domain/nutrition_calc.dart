import '../../../core/models/nutriments.dart';
import 'diary_entry.dart';

/// Value for a portion of [amount] (g or ml), from a per-100 value.
double? scaleTo(double? per100, double amount) =>
    per100 == null ? null : per100 * amount / 100;

Nutriments scalePortion(Nutriments per100, double amount) => Nutriments(
  kcal: scaleTo(per100.kcal, amount),
  protein: scaleTo(per100.protein, amount),
  fat: scaleTo(per100.fat, amount),
  carbs: scaleTo(per100.carbs, amount),
);

/// Sum of [items], unknown values counted as 0.
Nutriments sumNutriments(Iterable<Nutriments> items) {
  var kcal = 0.0, protein = 0.0, fat = 0.0, carbs = 0.0;
  for (final n in items) {
    kcal += n.kcal ?? 0;
    protein += n.protein ?? 0;
    fat += n.fat ?? 0;
    carbs += n.carbs ?? 0;
  }
  return Nutriments(kcal: kcal, protein: protein, fat: fat, carbs: carbs);
}

/// Sum of one nutrient over several entries.
///
/// [value] is null when none of the entries has data. [isPartial] is true
/// when some entries have data and some do not (the sum is a lower bound).
class MacroTotal {
  const MacroTotal(this.value, {this.isPartial = false});

  final double? value;
  final bool isPartial;

  static MacroTotal sum(Iterable<double?> values) {
    if (values.isEmpty) return const MacroTotal(0);
    final known = values.whereType<double>();
    if (known.isEmpty) return const MacroTotal(null);
    return MacroTotal(
      known.fold<double>(0, (a, b) => a + b),
      isPartial: known.length != values.length,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MacroTotal &&
      other.value == value &&
      other.isPartial == isPartial;

  @override
  int get hashCode => Object.hash(value, isPartial);

  @override
  String toString() => 'MacroTotal($value, partial: $isPartial)';
}

class NutritionSummary {
  const NutritionSummary({
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
  });

  factory NutritionSummary.of(Iterable<DiaryEntry> entries) {
    final portions = entries.map((e) => e.portion).toList();
    return NutritionSummary(
      kcal: MacroTotal.sum(portions.map((p) => p.kcal)),
      protein: MacroTotal.sum(portions.map((p) => p.protein)),
      fat: MacroTotal.sum(portions.map((p) => p.fat)),
      carbs: MacroTotal.sum(portions.map((p) => p.carbs)),
    );
  }

  final MacroTotal kcal;
  final MacroTotal protein;
  final MacroTotal fat;
  final MacroTotal carbs;

  bool get isPartial =>
      kcal.isPartial || protein.isPartial || fat.isPartial || carbs.isPartial;
}
