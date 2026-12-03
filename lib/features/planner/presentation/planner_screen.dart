import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/meal_type.dart';
import '../../product/presentation/product_screen.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../recipes/presentation/recipe_providers.dart';
import '../../search/presentation/search_screen.dart';
import '../../settings/presentation/settings_providers.dart';
import '../domain/meal_plan_generator.dart';
import '../domain/month_grid.dart';
import '../domain/plan_foods.dart';
import 'planner_providers.dart';

/// Meal plan: month calendar, the selected day's planned meals, moving
/// them to the diary and automatic planning.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  static Route<void> route() => MaterialPageRoute<void>(
    settings: const RouteSettings(name: ProductScreen.plannerRouteName),
    builder: (_) => const PlannerScreen(),
  );

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  late DateTime _month = firstOfMonth(ref.read(plannerDateProvider));

  void _changeMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  void _add(DateTime day, MealType meal) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SearchScreen(mealType: meal, planDate: day),
    ),
  );

  Future<void> _autoPlan(DateTime day) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AutoPlanSheet(start: day),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.autoPlanSaved)));
    }
  }

  Future<void> _moveToDiary(List<DiaryEntry> items) async {
    await ref.read(mealPlanControllerProvider).moveToDiary(items);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.movedToDiary)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(plannerDateProvider);
    final grid = monthGrid(_month);
    final plan =
        ref.watch(mealPlanRangeProvider((grid.first, grid.last))).value ??
        const <String, List<DiaryEntry>>{};
    final dayItems = plan[diaryDateKey(selected)] ?? const <DiaryEntry>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(S.planner),
        actions: [
          IconButton(
            tooltip: S.autoPlan,
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: () => _autoPlan(selected),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          _MonthCalendar(
            month: _month,
            grid: grid,
            selected: selected,
            plan: plan,
            onPrevious: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
            onSelect: (day) {
              ref.read(plannerDateProvider.notifier).select(day);
              if (day.month != _month.month) {
                setState(() => _month = firstOfMonth(day));
              }
            },
          ),
          const SizedBox(height: 16),
          _DayPlan(
            day: selected,
            items: dayItems,
            onAdd: (meal) => _add(selected, meal),
            onAutoPlan: () => _autoPlan(selected),
            onMoveToDiary: _moveToDiary,
          ),
        ],
      ),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.grid,
    required this.selected,
    required this.plan,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
  });

  final DateTime month;
  final List<DateTime> grid;
  final DateTime selected;
  final Map<String, List<DiaryEntry>> plan;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = dateOnly(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: S.previousMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: onPrevious,
                ),
                Expanded(
                  child: Text(
                    S.monthTitle(month),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: S.nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: onNext,
                ),
              ],
            ),
            Row(
              children: [
                for (final d in S.weekdaysShort)
                  Expanded(
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            for (var week = 0; week < grid.length ~/ 7; week++)
              Row(
                children: [
                  for (final day in grid.skip(week * 7).take(7))
                    Expanded(
                      child: _DayCell(
                        day: day,
                        inMonth: day.month == month.month,
                        isToday: day == today,
                        isSelected: day == selected,
                        kcal: planTotal(plan[diaryDateKey(day)] ?? const [])
                            .kcal,
                        planned: plan.containsKey(diaryDateKey(day)),
                        onTap: () => onSelect(day),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.kcal,
    required this.planned,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final double? kcal;
  final bool planned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = isSelected
        ? scheme.onPrimary
        : inMonth
        ? scheme.onSurface
        : scheme.onSurfaceVariant.withValues(alpha: 0.5);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isSelected ? scheme.primary : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isToday && !isSelected
              ? BorderSide(color: scheme.primary, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                if (planned)
                  Text(
                    kcal == null ? '•' : formatInteger(kcal!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: isSelected ? scheme.onPrimary : scheme.primary,
                    ),
                  )
                else
                  const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayPlan extends ConsumerWidget {
  const _DayPlan({
    required this.day,
    required this.items,
    required this.onAdd,
    required this.onAutoPlan,
    required this.onMoveToDiary,
  });

  final DateTime day;
  final List<DiaryEntry> items;
  final ValueChanged<MealType> onAdd;
  final VoidCallback onAutoPlan;
  final ValueChanged<List<DiaryEntry>> onMoveToDiary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final goals = ref.watch(dailyGoalsProvider);
    final meals = ref.watch(currentSettingsProvider).visibleMeals;
    final total = planTotal(items);
    final canMove = !day.isAfter(dateOnly(DateTime.now())) && items.isNotEmpty;
    final controller = ref.read(mealPlanControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(S.longDate(day), style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          goals == null
              ? formatKcal(total.kcal)
              : S.planKcalOfGoal(
                  formatInteger(total.kcal ?? 0),
                  formatInteger(goals.kcal),
                ),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (goals != null && goals.kcal > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: min(1, (total.kcal ?? 0) / goals.kcal),
              minHeight: 6,
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final meal in {...meals, for (final i in items) i.mealType})
          _MealPlanCard(
            meal: meal,
            items: [
              for (final i in items)
                if (i.mealType == meal) i,
            ],
            canMove: canMove,
            onAdd: () => onAdd(meal),
            onDelete: (item) => controller.delete(item.id!),
            onMove: (item) => onMoveToDiary([item]),
          ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          FilledButton.tonalIcon(
            onPressed: onAutoPlan,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text(S.autoPlan),
          ),
        if (canMove)
          FilledButton.icon(
            onPressed: () => onMoveToDiary(items),
            icon: const Icon(Icons.playlist_add_check_rounded),
            label: const Text(S.moveAllToDiary),
          ),
        if (items.isNotEmpty)
          TextButton.icon(
            onPressed: () => controller.clearDay(day),
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text(S.clearDay),
          ),
      ],
    );
  }
}

class _MealPlanCard extends StatelessWidget {
  const _MealPlanCard({
    required this.meal,
    required this.items,
    required this.canMove,
    required this.onAdd,
    required this.onDelete,
    required this.onMove,
  });

  final MealType meal;
  final List<DiaryEntry> items;
  final bool canMove;
  final VoidCallback onAdd;
  final ValueChanged<DiaryEntry> onDelete;
  final ValueChanged<DiaryEntry> onMove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kcal = planTotal(items).kcal;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            title: Text(S.mealType(meal), style: theme.textTheme.titleMedium),
            subtitle: Text(items.isEmpty ? S.nothingPlanned : formatKcal(kcal)),
            trailing: IconButton.filledTonal(
              tooltip: S.add,
              icon: const Icon(Icons.add_rounded),
              onPressed: onAdd,
            ),
          ),
          for (final item in items)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: 16, right: 4),
              title: Text(item.productName),
              subtitle: Text(
                '${formatAmount(item.amount, item.unit)} · '
                '${formatKcal(item.portion.kcal)}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (action) =>
                    action == 'move' ? onMove(item) : onDelete(item),
                itemBuilder: (_) => [
                  if (canMove)
                    const PopupMenuItem(
                      value: 'move',
                      child: Text(S.moveToDiary),
                    ),
                  const PopupMenuItem(value: 'delete', child: Text(S.delete)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Options, preview and saving of an automatic plan.
class AutoPlanSheet extends ConsumerStatefulWidget {
  const AutoPlanSheet({super.key, required this.start});

  final DateTime start;

  @override
  ConsumerState<AutoPlanSheet> createState() => _AutoPlanSheetState();
}

class _AutoPlanSheetState extends ConsumerState<AutoPlanSheet> {
  int _days = 1;
  bool _useRecipes = true;
  bool _skipPlanned = true;
  List<DiaryEntry>? _preview;
  bool _working = false;
  int _seed = DateTime.now().millisecondsSinceEpoch;

  List<DateTime> get _range => [
    for (var i = 0; i < _days; i++)
      DateTime(widget.start.year, widget.start.month, widget.start.day + i),
  ];

  Future<void> _generate() async {
    setState(() => _working = true);
    try {
      final catalog = await ref.read(genericFoodCatalogProvider.future);
      final recipes = _useRecipes
          ? await ref.read(recipesProvider.future)
          : const [];
      final range = _range;
      var days = range;
      if (_skipPlanned) {
        final planned = await ref.read(
          mealPlanRangeProvider((range.first, range.last)).future,
        );
        days = [
          for (final d in range)
            if (!planned.containsKey(diaryDateKey(d))) d,
        ];
      }
      final generator = MealPlanGenerator(
        foods: planFoods(
          catalog.foods,
          recipes: [for (final r in recipes) r.toProduct()],
        ),
        goals: ref.read(dailyGoalsProvider) ?? fallbackGoals,
        meals: ref.read(currentSettingsProvider).visibleMeals,
        random: Random(_seed++),
      );
      if (mounted) setState(() => _preview = generator.plan(days));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _save() async {
    final preview = _preview;
    if (preview == null) return;
    setState(() => _working = true);
    await ref.read(mealPlanControllerProvider).addAll(preview);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _preview;
    final byDay = <String, List<DiaryEntry>>{};
    for (final item in preview ?? const <DiaryEntry>[]) {
      (byDay[item.date] ??= []).add(item);
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(S.autoPlan, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              S.autoPlanBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              segments: [
                for (final n in const [1, 3, 7])
                  ButtonSegment(value: n, label: Text(S.daysCount(n))),
              ],
              selected: {_days},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() {
                _days = s.single;
                _preview = null;
              }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(S.useMyRecipes),
              value: _useRecipes,
              onChanged: (v) => setState(() {
                _useRecipes = v;
                _preview = null;
              }),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(S.skipPlannedDays),
              value: _skipPlanned,
              onChanged: (v) => setState(() {
                _skipPlanned = v;
                _preview = null;
              }),
            ),
            if (preview != null && preview.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(S.autoPlanNothing),
              ),
            for (final entry in byDay.entries) ...[
              const SizedBox(height: 8),
              Text(
                '${S.longDate(DateTime.parse(entry.key))} · '
                '${formatKcal(planTotal(entry.value).kcal)}',
                style: theme.textTheme.titleSmall,
              ),
              for (final item in entry.value)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 2),
                  child: Text(
                    '${S.mealType(item.mealType)}: ${item.productName} '
                    '${formatAmount(item.amount, item.unit)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
            const SizedBox(height: 16),
            if (preview == null || preview.isEmpty)
              FilledButton.icon(
                onPressed: _working ? null : _generate,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text(S.autoPlanGenerate),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _working ? null : _generate,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text(S.autoPlanAgain),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _working ? null : _save,
                      child: const Text(S.save),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Text(
              S.autoPlanNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
