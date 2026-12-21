import '../../../core/strings.dart';
import '../../diary/domain/diary_entry.dart';
import '../../stats/domain/weight_entry.dart';
import '../../tracking/domain/tracking.dart';
import '../../training/domain/workout.dart';

/// CSV for a Polish Excel: `;` between fields, decimal comma, CRLF. Fields
/// with a separator, quote or line break are quoted.
String toCsv(List<List<Object?>> rows) {
  final buffer = StringBuffer();
  for (final row in rows) {
    buffer
      ..write(row.map(csvField).join(';'))
      ..write('\r\n');
  }
  return buffer.toString();
}

String csvField(Object? value) {
  final text = switch (value) {
    null => '',
    final double v => _number(v),
    final bool v => v ? S.csvYes : S.csvNo,
    _ => value.toString(),
  };
  if (text.contains(RegExp('[;"\r\n]'))) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

/// Up to two decimals, no trailing zeros, decimal comma.
String _number(double v) {
  final fixed = v.toStringAsFixed(2);
  final trimmed = fixed.contains('.')
      ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
      : fixed;
  return trimmed.replaceAll('.', ',');
}

/// Diary entries with the nutrients of the eaten portion.
String diaryCsv(List<DiaryEntry> entries) => toCsv([
  S.csvDiaryHeader,
  for (final e in entries)
    [
      e.date,
      S.mealType(e.mealType),
      e.productName,
      e.amount,
      e.unit.symbol,
      e.portion.kcal,
      e.portion.protein,
      e.portion.fat,
      e.portion.carbs,
    ],
]);

String weightCsv(List<WeightEntry> entries) => toCsv([
  S.csvWeightHeader,
  for (final e in entries) [e.date, e.kg],
]);

/// Water and supplements per day, oldest first.
String trackingCsv(Map<String, DayTracking> days) => toCsv([
  S.csvTrackingHeader,
  for (final date in days.keys.toList()..sort())
    [
      date,
      days[date]!.waterMl,
      for (final s in Supplement.values) days[date]!.took(s),
    ],
]);

/// One row per planned exercise on each day with any tick, oldest first.
String trainingCsv(WorkoutPlan plan, Map<String, Set<int>> checks) => toCsv([
  S.csvTrainingHeader,
  for (final date in checks.keys.toList()..sort())
    if (plan.forDate(DateTime.parse(date)) case final day?)
      for (final e in day.exercises)
        [
          date,
          day.name,
          e.name,
          e.sets,
          e.reps,
          e.weightKg,
          checks[date]!.contains(e.id),
        ],
]);
