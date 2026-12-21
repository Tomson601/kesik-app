import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../domain/workout.dart';
import 'plan_editor_screen.dart';
import 'training_providers.dart';
import 'workout_checklist.dart';

/// "Trening": today's (or the picked day's) workout to tick off.
class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key});

  void _openPlan(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const PlanEditorScreen()));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final plan = ref.watch(workoutPlanProvider);
    final date = ref.watch(trainingDateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(S.training),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text(S.editPlan),
            onPressed: () => _openPlan(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: switch (plan) {
        AsyncData(:final value) when value.isEmpty => _EmptyPlan(
          onCreate: () => _openPlan(context),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            _TrainingWeekStrip(plan: value, selected: date),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: WorkoutChecklist(date: date),
              ),
            ),
          ],
        ),
        AsyncError() => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(S.trainingLoadError),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(workoutPlanProvider),
                child: const Text(S.retry),
              ),
            ],
          ),
        ),
        _ => Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
      },
    );
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fitness_center_rounded,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(S.noPlanTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              S.noPlanBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text(S.createPlan),
              onPressed: onCreate,
            ),
          ],
        ),
      ),
    );
  }
}

/// Monday–Sunday with the planned workouts marked; tap a day to open it.
class _TrainingWeekStrip extends ConsumerWidget {
  const _TrainingWeekStrip({required this.plan, required this.selected});

  final WorkoutPlan plan;
  final DateTime selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notifier = ref.read(trainingDateProvider.notifier);
    final today = dateOnly(DateTime.now());
    final monday = DateTime(
      selected.year,
      selected.month,
      selected.day - (selected.weekday - 1),
    );
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final checks =
        ref
            .watch(
              workoutChecksRangeProvider((
                diaryDateKey(monday),
                diaryDateKey(sunday),
              )),
            )
            .value ??
        const <String, Set<int>>{};

    return Row(
      children: [
        IconButton(
          tooltip: S.previousWeek,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => notifier.shift(-7),
        ),
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = DateTime(monday.year, monday.month, monday.day + i);
                final workout = plan.forDate(day);
                final progress = workout == null
                    ? null
                    : WorkoutProgress.of(
                        workout,
                        checks[diaryDateKey(day)] ?? const {},
                      );
                final isSelected = day == selected;
                final isToday = day == today;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => notifier.select(day),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? scheme.primary : null,
                      borderRadius: BorderRadius.circular(14),
                      border: isToday && !isSelected
                          ? Border.all(color: scheme.primary)
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          S.weekdaysShort[i],
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isSelected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${day.day}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isSelected ? scheme.onPrimary : null,
                          ),
                        ),
                        SizedBox(
                          height: 16,
                          child: progress == null
                              ? null
                              : Icon(
                                  progress.complete
                                      ? Icons.check_circle_rounded
                                      : Icons.fitness_center_rounded,
                                  size: 14,
                                  color: isSelected
                                      ? scheme.onPrimary
                                      : progress.complete
                                      ? scheme.primary
                                      : scheme.outline,
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        IconButton(
          tooltip: S.nextWeek,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: () => notifier.shift(7),
        ),
      ],
    );
  }
}
