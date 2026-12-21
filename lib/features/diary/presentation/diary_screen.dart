import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/calorie_ring.dart';
import '../../../core/widgets/macro_progress.dart';
import '../../food_recognition/presentation/food_recognition_screen.dart';
import '../../planner/presentation/planner_screen.dart';
import '../../product/presentation/product_image.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../scanner/presentation/scanner_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../stats/presentation/stats_screen.dart';
import '../../tracking/presentation/tracking_card.dart';
import '../domain/diary_date.dart';
import '../domain/diary_entry.dart';
import '../domain/meal_type.dart';
import '../domain/nutrition_calc.dart';
import 'diary_providers.dart';
import 'week_strip.dart';
import '../../stores/presentation/store_badge.dart';

class DiaryScreen extends ConsumerWidget {
  const DiaryScreen({super.key});

  static void openSearch(BuildContext context, [MealType? mealType]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SearchScreen(mealType: mealType)),
    );
  }

  static void openScanner(BuildContext context, [MealType? mealType]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScannerScreen(mealType: mealType),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(selectedDateProvider);
    final entries = ref.watch(diaryEntriesProvider);
    final today = dateOnly(DateTime.now());
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'dish-photo',
            tooltip: S.dishPhoto,
            onPressed: () => recognizeDish(context, ref),
            child: const Icon(Icons.restaurant_rounded),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'scan',
            onPressed: () => openScanner(context),
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text(S.scan),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dayLabel(date, today),
                            style: theme.textTheme.headlineMedium,
                          ),
                          Text(
                            DateFormat('EEEE, d MMMM', 'pl_PL').format(date),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: S.searchTitle,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => openSearch(context),
                    ),
                    IconButton(
                      tooltip: S.planner,
                      icon: const Icon(Icons.event_note_rounded),
                      onPressed: () =>
                          Navigator.of(context).push(PlannerScreen.route()),
                    ),
                    IconButton(
                      tooltip: S.stats,
                      icon: const Icon(Icons.insights_rounded),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const StatsScreen(),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: S.settings,
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(8, 12, 8, 4),
              sliver: SliverToBoxAdapter(child: WeekStrip()),
            ),
            ...switch (entries) {
              AsyncData(:final value) => _content(value),
              AsyncError() => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(S.diaryLoadError),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => ref.invalidate(diaryEntriesProvider),
                          child: const Text(S.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              _ => [
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _content(List<DiaryEntry> entries) => [
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      sliver: SliverToBoxAdapter(child: _DiaryBody(entries: entries)),
    ),
  ];
}

/// "Dziś", "Wczoraj" or e.g. "poniedziałek".
String dayLabel(DateTime date, DateTime today) {
  final diff = today.difference(dateOnly(date)).inDays;
  if (diff == 0) return S.today;
  if (diff == 1) return S.yesterday;
  final weekday = DateFormat('EEEE', 'pl_PL').format(date);
  return weekday[0].toUpperCase() + weekday.substring(1);
}

class _DiaryBody extends ConsumerStatefulWidget {
  const _DiaryBody({required this.entries});

  final List<DiaryEntry> entries;

  @override
  ConsumerState<_DiaryBody> createState() => _DiaryBodyState();
}

class _DiaryBodyState extends ConsumerState<_DiaryBody> {
  /// Entries swiped away but possibly still in the (reloading) provider data.
  /// A dismissed Dismissible must leave the tree immediately. Ids are never
  /// reused (AUTOINCREMENT), so the set does not need clearing.
  final _removedIds = <int>{};

  Future<void> _delete(DiaryEntry entry) async {
    final id = entry.id;
    if (id == null) return;
    setState(() => _removedIds.add(id));
    final controller = ref.read(diaryControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.delete(id);
    } catch (_) {
      if (mounted) setState(() => _removedIds.remove(id));
      messenger.showSnackBar(const SnackBar(content: Text(S.genericError)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: const Text(S.entryDeleted),
        action: SnackBarAction(
          label: S.undo,
          onPressed: () => controller.add(entry),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(dailyGoalsProvider);
    final visibleMeals = ref.watch(
      currentSettingsProvider.select((s) => s.visibleMeals),
    );
    final entries = widget.entries
        .where((e) => !_removedIds.contains(e.id))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryCard(
          summary: NutritionSummary.of(entries),
          kcalGoal: goals?.kcal,
          proteinGoal: goals?.protein,
          fatGoal: goals?.fat,
          carbsGoal: goals?.carbs,
        ),
        const SizedBox(height: 12),
        TrackingCard(date: diaryDateKey(ref.watch(selectedDateProvider))),
        for (final type in MealType.values.where(
          (m) =>
              visibleMeals.contains(m) || entries.any((e) => e.mealType == m),
        )) ...[
          const SizedBox(height: 12),
          _MealCard(
            type: type,
            entries: entries.where((e) => e.mealType == type).toList(),
            onDelete: _delete,
          ),
        ],
      ],
    );
  }
}

/// Day totals: calorie ring + macro bars. Goals are optional.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.summary,
    this.kcalGoal,
    this.proteinGoal,
    this.fatGoal,
    this.carbsGoal,
  });

  final NutritionSummary summary;
  final double? kcalGoal;
  final double? proteinGoal;
  final double? fatGoal;
  final double? carbsGoal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MacroColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CalorieRing(
                  eaten: summary.kcal.value ?? 0,
                  goal: kcalGoal,
                  size: 148,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      MacroProgress(
                        label: S.protein,
                        value: summary.protein.value,
                        goal: proteinGoal,
                        color: colors.protein,
                      ),
                      const SizedBox(height: 12),
                      MacroProgress(
                        label: S.fat,
                        value: summary.fat.value,
                        goal: fatGoal,
                        color: colors.fat,
                      ),
                      const SizedBox(height: 12),
                      MacroProgress(
                        label: S.carbs,
                        value: summary.carbs.value,
                        goal: carbsGoal,
                        color: colors.carbs,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (summary.isPartial) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      S.partialData,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

IconData mealIcon(MealType type) => switch (type) {
  MealType.breakfast => Icons.free_breakfast_outlined,
  MealType.lunch => Icons.lunch_dining_outlined,
  MealType.dinner => Icons.dinner_dining_outlined,
  MealType.snack => Icons.cookie_outlined,
};

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.type,
    required this.entries,
    required this.onDelete,
  });

  final MealType type;
  final List<DiaryEntry> entries;
  final ValueChanged<DiaryEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kcal = NutritionSummary.of(entries).kcal.value;
    final subtitle = entries.isEmpty
        ? S.emptyMeal
        : '${formatKcal(kcal)} · ${S.itemsCount(entries.length)}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    mealIcon(type),
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.mealType(type),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: S.add,
                  icon: const Icon(Icons.add_rounded),
                  onPressed: () => DiaryScreen.openSearch(context, type),
                ),
              ],
            ),
          ),
          for (final entry in entries) ...[
            const Divider(indent: 16, endIndent: 16),
            Dismissible(
              key: ValueKey(entry.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                color: theme.colorScheme.errorContainer,
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
              onDismissed: (_) => onDelete(entry),
              child: _EntryTile(entry: entry),
            ),
          ],
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});

  final DiaryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = entry.portion;
    String macro(String letter, double? v) =>
        '$letter ${v == null ? '–' : formatInteger(v)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          ProductImage(barcode: entry.barcode, size: 40, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.productName,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (entry.stores.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      StoreBadges(entry.stores, size: 16, max: 2),
                    ],
                  ],
                ),
                Text(
                  '${formatAmount(entry.amount, entry.unit)} · '
                  '${macro('B', p.protein)}  ${macro('T', p.fat)}  '
                  '${macro('W', p.carbs)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(formatKcal(p.kcal), style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}
