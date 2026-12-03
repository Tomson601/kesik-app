import '../../../core/models/json_utils.dart';

/// Body weight measured on [date] (`yyyy-MM-dd`).
class WeightEntry {
  const WeightEntry({required this.date, required this.kg});

  final String date;
  final double kg;

  DateTime get day => DateTime.parse(date);

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
    date: json['date'] as String,
    kg: parseNullableDouble(json['kg']) ?? 0,
  );

  Map<String, dynamic> toJson() => {'date': date, 'kg': kg};

  WeightEntry copyWith({String? date, double? kg}) =>
      WeightEntry(date: date ?? this.date, kg: kg ?? this.kg);

  @override
  bool operator ==(Object other) =>
      other is WeightEntry && other.date == date && other.kg == kg;

  @override
  int get hashCode => Object.hash(date, kg);

  @override
  String toString() => 'WeightEntry($date, $kg kg)';
}

/// Change between the first and the last measurement.
class WeightTrend {
  const WeightTrend({required this.changeKg, required this.days});

  final double changeKg;
  final int days;

  /// Null with fewer than two measurements. [entries] must be sorted by date.
  static WeightTrend? of(List<WeightEntry> entries) {
    if (entries.length < 2) return null;
    final first = entries.first;
    final last = entries.last;
    return WeightTrend(
      changeKg: last.kg - first.kg,
      days: last.day.difference(first.day).inDays,
    );
  }
}
