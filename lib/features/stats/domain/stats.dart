import '../../../core/models/nutriments.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/nutrition_calc.dart';

/// Period shown in the statistics, ending today.
enum StatsRange {
  week(7),
  month(30),
  quarter(90);

  const StatsRange(this.days);

  final int days;

  /// First day of the range ending on [today].
  DateTime startFor(DateTime today) {
    final t = dateOnly(today);
    return DateTime(t.year, t.month, t.day - (days - 1));
  }
}

/// Totals of one day.
class DayTotal {
  const DayTotal({
    required this.date,
    required this.summary,
    required this.entryCount,
  });

  final DateTime date;
  final NutritionSummary summary;
  final int entryCount;

  bool get logged => entryCount > 0;

  double? get kcal => logged ? summary.kcal.value : null;
}

/// A product eaten often in the period.
class TopItem {
  const TopItem({required this.name, required this.count, this.kcal});

  final String name;
  final int count;

  /// Energy from all entries of the product; null when unknown.
  final double? kcal;

  @override
  bool operator ==(Object other) =>
      other is TopItem &&
      other.name == name &&
      other.count == count &&
      other.kcal == kcal;

  @override
  int get hashCode => Object.hash(name, count, kcal);

  @override
  String toString() => 'TopItem($name, $count×, $kcal kcal)';
}

/// Share of energy from macros, in percent (protein 4, fat 9, carbs 4
/// kcal/g). Null when there is no macro data.
({double protein, double fat, double carbs})? energyShare(Nutriments n) {
  final p = (n.protein ?? 0) * 4;
  final f = (n.fat ?? 0) * 9;
  final c = (n.carbs ?? 0) * 4;
  final total = p + f + c;
  if (total <= 0) return null;
  return (
    protein: p * 100 / total,
    fat: f * 100 / total,
    carbs: c * 100 / total,
  );
}

/// Statistics for a period.
class Stats {
  const Stats({
    required this.days,
    required this.average,
    required this.top,
    this.daysOnTarget,
  });

  /// Every day of the period, oldest first (days without entries included).
  final List<DayTotal> days;

  /// Average per logged day (days without entries are skipped, as they
  /// usually mean "not tracked", not "ate nothing").
  final Nutriments average;

  /// Logged days within ±[kcalTolerance] of the kcal goal; null without one.
  final int? daysOnTarget;

  final List<TopItem> top;

  static const kcalTolerance = 0.10;

  int get loggedDays => days.where((d) => d.logged).length;

  /// Computes statistics of [entries] for the days [from]..[to].
  factory Stats.compute({
    required List<DiaryEntry> entries,
    required DateTime from,
    required DateTime to,
    double? kcalGoal,
    int topCount = 5,
  }) {
    final byDate = <String, List<DiaryEntry>>{};
    for (final e in entries) {
      (byDate[e.date] ??= []).add(e);
    }

    final days = <DayTotal>[];
    for (
      var d = dateOnly(from);
      !d.isAfter(dateOnly(to));
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final dayEntries = byDate[diaryDateKey(d)] ?? const <DiaryEntry>[];
      days.add(
        DayTotal(
          date: d,
          summary: NutritionSummary.of(dayEntries),
          entryCount: dayEntries.length,
        ),
      );
    }

    final logged = days.where((d) => d.logged).toList();
    double? avg(MacroTotal Function(NutritionSummary s) pick) {
      final values = logged.map((d) => pick(d.summary).value).nonNulls;
      if (values.isEmpty) return null;
      return values.fold<double>(0, (a, b) => a + b) / values.length;
    }

    int? onTarget;
    if (kcalGoal != null && kcalGoal > 0) {
      onTarget = logged.where((d) {
        final kcal = d.kcal;
        return kcal != null &&
            (kcal - kcalGoal).abs() <= kcalGoal * kcalTolerance;
      }).length;
    }

    return Stats(
      days: days,
      average: Nutriments(
        kcal: avg((s) => s.kcal),
        protein: avg((s) => s.protein),
        fat: avg((s) => s.fat),
        carbs: avg((s) => s.carbs),
      ),
      daysOnTarget: onTarget,
      top: topItems(entries, count: topCount),
    );
  }
}

/// Most frequent products, by number of entries, then by energy.
List<TopItem> topItems(List<DiaryEntry> entries, {int count = 5}) {
  final groups = <String, List<DiaryEntry>>{};
  for (final e in entries) {
    final key = e.barcode ?? e.productName.trim().toLowerCase();
    (groups[key] ??= []).add(e);
  }
  final items = [
    for (final group in groups.values)
      TopItem(
        // The latest name, in case the product was renamed.
        name: group.last.productName,
        count: group.length,
        kcal: MacroTotal.sum(group.map((e) => e.portion.kcal)).value,
      ),
  ];
  items.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : (b.kcal ?? 0).compareTo(a.kcal ?? 0);
  });
  return items.take(count).toList();
}

/// Consecutive days with entries, ending today. A streak that ended
/// yesterday still counts (today may not be logged yet).
int loggingStreak(Iterable<String> loggedDates, DateTime today) {
  final dates = loggedDates.toSet();
  var day = dateOnly(today);
  if (!dates.contains(diaryDateKey(day))) {
    day = DateTime(day.year, day.month, day.day - 1);
  }
  var streak = 0;
  while (dates.contains(diaryDateKey(day))) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}
