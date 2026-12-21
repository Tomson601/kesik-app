import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../domain/workout.dart';
import 'training_providers.dart';

/// "4 × 8–10 · 60 kg"; empty when nothing is set.
String exerciseDetails(Exercise e) {
  final parts = <String>[
    if (e.sets != null && e.reps != null)
      '${e.sets} × ${e.reps}'
    else if (e.sets != null)
      S.setsCount(e.sets!)
    else if (e.reps != null)
      e.reps!,
    if (e.weightKg != null) S.weightKg(e.weightKg!),
  ];
  return parts.join(' · ');
}

/// The workout planned on [date] with a checkbox per exercise.
class WorkoutChecklist extends ConsumerWidget {
  const WorkoutChecklist({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final plan = ref.watch(workoutPlanProvider);
    final key = diaryDateKey(date);
    final checks = ref.watch(workoutChecksProvider(key));

    if (plan.hasError || checks.hasError) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(S.trainingLoadError),
      );
    }
    if (!plan.hasValue || !checks.hasValue) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final day = plan.requireValue.forDate(date);
    final checked = checks.requireValue;
    if (day == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            Icon(
              Icons.self_improvement_rounded,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(S.restDay, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              S.restDayHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final progress = WorkoutProgress.of(day, checked);
    final controller = ref.read(trainingControllerProvider);

    Future<void> toggle(Exercise e, bool value) =>
        controller.setChecked(key, e.id!, value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(day.name, style: theme.textTheme.titleLarge),
                  Text(
                    plan.requireValue.cycle.rotates
                        ? '${S.longDate(date)} · ${S.weekName(day.week)}'
                        : S.longDate(date),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (progress.total > 0)
              Text(
                '${progress.done}/${progress.total}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: progress.complete ? theme.colorScheme.primary : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (progress.total > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.fraction,
              minHeight: 8,
            ),
          ),
        if (progress.complete) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.emoji_events_outlined,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                S.workoutComplete,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        if (day.exercises.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              S.noExercises,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final e in day.exercises)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: checked.contains(e.id),
            onChanged: (v) => toggle(e, v ?? false),
            title: Text(
              e.name,
              style: checked.contains(e.id)
                  ? TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: theme.colorScheme.onSurfaceVariant,
                    )
                  : null,
            ),
            subtitle: exerciseDetails(e).isEmpty
                ? null
                : Text(exerciseDetails(e)),
          ),
        if (day.exercises.length > 1) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: Icon(
                progress.complete
                    ? Icons.remove_done_rounded
                    : Icons.done_all_rounded,
              ),
              label: Text(progress.complete ? S.uncheckAll : S.checkAll),
              onPressed: () async {
                for (final e in day.exercises) {
                  await toggle(e, !progress.complete);
                }
              },
            ),
          ),
        ],
      ],
    );
  }
}
