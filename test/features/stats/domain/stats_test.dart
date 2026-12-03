import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/stats/domain/stats.dart';
import 'package:kesik/features/stats/domain/weight_entry.dart';

DiaryEntry entry(
  String date,
  String name,
  double kcalPer100, {
  double amount = 100,
  String? barcode,
  Nutriments? per100,
}) => DiaryEntry(
  barcode: barcode,
  productName: name,
  amount: amount,
  mealType: MealType.lunch,
  date: date,
  createdAt: DateTime.parse(date),
  per100: per100 ?? Nutriments(kcal: kcalPer100),
);

void main() {
  final today = DateTime(2026, 12, 3);

  test('range starts days - 1 before today, across months', () {
    expect(StatsRange.week.startFor(today), DateTime(2026, 11, 27));
    expect(
      StatsRange.month.startFor(DateTime(2026, 3, 1)),
      DateTime(2026, 1, 31),
    );
  });

  test('every day is listed; averages skip days without entries', () {
    final stats = Stats.compute(
      entries: [
        entry('2026-12-01', 'Owsianka', 1800),
        entry('2026-12-03', 'Zupa', 1000),
        entry('2026-12-03', 'Chleb', 1400),
      ],
      from: DateTime(2026, 11, 27),
      to: today,
      kcalGoal: 2000,
    );
    expect(stats.days, hasLength(7));
    expect(stats.days.first.date, DateTime(2026, 11, 27));
    expect(stats.days.map((d) => d.kcal), [
      null,
      null,
      null,
      null,
      1800,
      null,
      2400,
    ]);
    expect(stats.loggedDays, 2);
    expect(stats.average.kcal, 2100);
    expect(stats.average.protein, isNull, reason: 'no data is not zero');
    // 1800 is within 10% of 2000, 2400 is not.
    expect(stats.daysOnTarget, 1);
  });

  test('no goal means no on-target count', () {
    final stats = Stats.compute(entries: const [], from: today, to: today);
    expect(stats.daysOnTarget, isNull);
    expect(stats.loggedDays, 0);
    expect(stats.average, Nutriments.empty);
  });

  test('top items group by barcode, then name, sorted by count', () {
    final top = topItems([
      entry('2026-12-01', 'Jogurt', 60, barcode: '1'),
      entry('2026-12-02', 'Jogurt naturalny', 60, barcode: '1'),
      entry('2026-12-02', 'Banan', 90),
      entry('2026-12-03', 'banan ', 90),
      entry('2026-12-03', 'Banan', 90),
      entry('2026-12-03', 'Pizza', 270, amount: 300),
    ], count: 2);
    expect(top, const [
      TopItem(name: 'Banan', count: 3, kcal: 270),
      TopItem(name: 'Jogurt naturalny', count: 2, kcal: 120),
    ]);
  });

  test('streak counts consecutive days and survives an unlogged today', () {
    final dates = ['2026-12-03', '2026-12-02', '2026-12-01', '2026-11-28'];
    expect(loggingStreak(dates, today), 3);
    expect(loggingStreak(dates.skip(1), today), 2, reason: 'ended yesterday');
    expect(loggingStreak(['2026-11-30'], today), 0);
    expect(loggingStreak(const [], today), 0);
  });

  test('energy share uses 4 / 9 / 4 kcal per gram', () {
    final share = energyShare(
      const Nutriments(protein: 100, fat: 0, carbs: 100),
    )!;
    expect(share.protein, 50);
    expect(share.fat, 0);
    expect(share.carbs, 50);
    expect(energyShare(Nutriments.empty), isNull);
  });

  test('weight trend between first and last measurement', () {
    final trend = WeightTrend.of(const [
      WeightEntry(date: '2026-11-01', kg: 82),
      WeightEntry(date: '2026-11-15', kg: 81.2),
      WeightEntry(date: '2026-12-01', kg: 80.5),
    ])!;
    expect(trend.changeKg, closeTo(-1.5, 1e-9));
    expect(trend.days, 30);
    expect(
      WeightTrend.of(const [WeightEntry(date: '2026-11-01', kg: 82)]),
      isNull,
    );
  });
}
