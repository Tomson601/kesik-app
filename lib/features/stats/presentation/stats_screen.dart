import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/macro_donut.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/profile_providers.dart';
import '../domain/stats.dart';
import '../domain/weight_entry.dart';
import 'charts.dart';
import 'stats_providers.dart';
import 'weight_dialog.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(statsRangeProvider);
    final stats = ref.watch(statsProvider);
    final goals = ref.watch(dailyGoalsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(S.stats)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          SegmentedButton<StatsRange>(
            segments: [
              for (final r in StatsRange.values)
                ButtonSegment(value: r, label: Text(S.rangeLabel(r))),
            ],
            selected: {range},
            showSelectedIcon: false,
            onSelectionChanged: (s) =>
                ref.read(statsRangeProvider.notifier).select(s.single),
          ),
          const SizedBox(height: 16),
          switch (stats) {
            AsyncData(:final value) => _StatsBody(
              stats: value,
              range: range,
              goals: goals,
            ),
            AsyncError() => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text(S.genericError)),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          },
          const SizedBox(height: 12),
          const _WeightCard(),
        ],
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody({
    required this.stats,
    required this.range,
    required this.goals,
  });

  final Stats stats;
  final StatsRange range;
  final DailyGoals? goals;

  String _label(DateTime d, int index) => switch (range) {
    StatsRange.week => S.weekdaysShort[d.weekday - 1],
    // Every 7th / 15th day, counted from today backwards.
    StatsRange.month =>
      (stats.days.length - 1 - index) % 7 == 0
          ? DateFormat('d.MM').format(d)
          : '',
    StatsRange.quarter =>
      (stats.days.length - 1 - index) % 30 == 0
          ? DateFormat('d.MM').format(d)
          : '',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final streak = ref.watch(streakProvider).value ?? 0;
    final logged = stats.loggedDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          title: S.calories,
          children: [
            if (logged == 0)
              Text(S.noEntriesInRange, style: muted)
            else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatKcal(stats.average.kcal),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(S.avgPerDay, style: muted)),
                ],
              ),
              if (goals != null)
                Text(S.goalLabel(formatKcal(goals!.kcal)), style: muted),
              const SizedBox(height: 16),
              KcalBarChart(
                values: [for (final d in stats.days) d.kcal],
                labels: [
                  for (var i = 0; i < stats.days.length; i++)
                    _label(stats.days[i].date, i),
                ],
                goal: goals?.kcal,
              ),
              if (stats.daysOnTarget != null) ...[
                const SizedBox(height: 12),
                Text(S.onTarget(stats.daysOnTarget!, logged), style: muted),
              ],
            ],
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Tile(
                icon: Icons.local_fire_department_outlined,
                label: S.streak,
                value: S.daysCount(streak),
                hint: S.streakHint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Tile(
                icon: Icons.event_available_outlined,
                label: S.loggedDays,
                value: S.outOf(logged, stats.days.length),
                hint: S.rangeLabel(range),
              ),
            ),
          ],
        ),
        if (logged > 0) ...[
          const SizedBox(height: 12),
          _MacroCard(average: stats.average, goals: goals),
        ],
        if (stats.top.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Card(
            title: S.topProducts,
            children: [
              for (final (i, item) in stats.top.indexed)
                Row(
                  children: [
                    SizedBox(width: 24, child: Text('${i + 1}.', style: muted)),
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      S.timesEaten(item.count, formatKcal(item.kcal)),
                      style: muted,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MacroCard extends StatelessWidget {
  const _MacroCard({required this.average, this.goals});

  final Nutriments average;
  final DailyGoals? goals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MacroColors.of(context);
    final share = energyShare(average);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget line(
      String label,
      Color color,
      double? grams,
      double? pct,
      double? goal,
    ) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                [
                  formatGrams(grams),
                  if (pct != null) '${formatInteger(pct)}%',
                ].join(' · '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (goal != null)
                Text(S.goalGrams(formatGrams(goal)), style: muted),
            ],
          ),
        ],
      ),
    );

    return _Card(
      title: S.macrosAverage,
      children: [
        Row(
          children: [
            MacroDonut(nutriments: average, size: 104),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                children: [
                  line(
                    S.protein,
                    colors.protein,
                    average.protein,
                    share?.protein,
                    goals?.protein,
                  ),
                  line(S.fat, colors.fat, average.fat, share?.fat, goals?.fat),
                  line(
                    S.carbs,
                    colors.carbs,
                    average.carbs,
                    share?.carbs,
                    goals?.carbs,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeightCard extends ConsumerWidget {
  const _WeightCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final range = ref.watch(statsRangeProvider);
    final today = ref.watch(statsTodayProvider);
    final entries = ref.watch(weightEntriesProvider).value ?? const [];
    final latest = ref.watch(latestWeightProvider).value;
    final trend = WeightTrend.of(entries);
    String kg(double v) => '${formatNumber(v)} ${S.kg}';

    return _Card(
      title: S.weightSection,
      children: [
        if (latest == null)
          Text(S.noWeight, style: muted)
        else ...[
          Text(
            S.latestWeight(
              kg(latest.kg),
              DateFormat('d MMMM', 'pl_PL').format(latest.day),
            ),
            style: theme.textTheme.bodyMedium,
          ),
          if (trend != null)
            Text(
              S.weightChange(
                '${trend.changeKg > 0
                    ? '+'
                    : trend.changeKg < 0
                    ? '−'
                    : ''}'
                '${kg(trend.changeKg.abs())}',
                trend.days,
              ),
              style: muted,
            ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            WeightChart(
              points: [for (final e in entries) (e.day, e.kg)],
              from: range.startFor(today),
              to: today,
              formatValue: (v) => formatNumber(v),
            ),
          ],
        ],
        OutlinedButton.icon(
          onPressed: () => recordWeight(context, ref),
          icon: const Icon(Icons.monitor_weight_outlined),
          label: const Text(S.addWeight),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(label, style: muted),
            Text(value, style: theme.textTheme.titleLarge),
            Text(hint, style: muted),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
