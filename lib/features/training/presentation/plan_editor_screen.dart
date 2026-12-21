import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/json_utils.dart';
import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../../export/data/export_files.dart';
import '../../export/presentation/export_providers.dart';
import '../domain/plan_text.dart';
import '../domain/workout.dart';
import 'training_providers.dart';
import 'workout_checklist.dart';

/// The plan: the cycle (none, A/B, A/B/C), then one row per weekday of the
/// selected week; tap a day to edit it. The menu exports and imports the
/// plan as a text file.
class PlanEditorScreen extends ConsumerStatefulWidget {
  const PlanEditorScreen({super.key});

  @override
  ConsumerState<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

enum _PlanMenu { export, import }

class _PlanEditorScreenState extends ConsumerState<PlanEditorScreen> {
  /// Week shown in the list (0 = A).
  var _week = 0;

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export(WorkoutPlan plan) async {
    try {
      await ref.read(exportFilesProvider).share([
        ExportFile(
          exportFileName('plan', DateTime.now(), 'txt'),
          encodePlanText(plan),
        ),
      ], subject: S.planExportSubject);
    } catch (_) {
      _snack(S.exportFailed);
    }
  }

  Future<void> _import() async {
    final String? text;
    try {
      text = await ref.read(exportFilesProvider).pickText();
    } catch (_) {
      _snack(S.planImportFailed);
      return;
    }
    if (text == null || !mounted) return;
    final WorkoutPlan plan;
    try {
      plan = decodePlanText(text);
    } on PlanTextException catch (e) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(S.planImportErrorTitle),
          content: Text(
            e.line > 0 ? S.planTextLine(e.line, e.message) : e.message,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(S.ok),
            ),
          ],
        ),
      );
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(S.planImportConfirmTitle),
        content: Text(
          S.planImportConfirmBody(plan.days.length, plan.cycle.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(S.planImportConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(trainingControllerProvider).replacePlan(plan);
    setState(() => _week = 0);
    _snack(S.planImported);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = ref.watch(workoutPlanProvider).value ?? WorkoutPlan.empty;
    final cycle = plan.cycle;
    final controller = ref.read(trainingControllerProvider);
    final today = dateOnly(DateTime.now());
    final week = _week.clamp(0, cycle.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: const Text(S.weeklyPlan),
        actions: [
          PopupMenuButton<_PlanMenu>(
            onSelected: (choice) => switch (choice) {
              _PlanMenu.export => _export(plan),
              _PlanMenu.import => _import(),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _PlanMenu.export,
                enabled: !plan.isEmpty,
                child: const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.upload_file_outlined),
                  title: Text(S.planExport),
                ),
              ),
              const PopupMenuItem(
                value: _PlanMenu.import,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.file_open_outlined),
                  title: Text(S.planImport),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(S.trainingCycle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: [
                      for (var n = 1; n <= maxCycleLength; n++)
                        ButtonSegment(value: n, label: Text(S.cycleName(n))),
                    ],
                    selected: {cycle.length},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) =>
                        controller.saveCycle(cycle.withLength(s.single, today)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cycle.rotates
                        ? S.cycleHint(cycle.length)
                        : S.weeklyPlanHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (cycle.rotates)
                    Row(
                      children: [
                        const Expanded(child: Text(S.currentWeekIs)),
                        DropdownButton<int>(
                          value: plan.weekOf(today),
                          underline: const SizedBox.shrink(),
                          onChanged: (w) => controller.saveCycle(
                            TrainingCycle.withCurrentWeek(
                              cycle.length,
                              w!,
                              today,
                            ),
                          ),
                          items: [
                            for (var w = 0; w < cycle.length; w++)
                              DropdownMenuItem(
                                value: w,
                                child: Text(S.weekName(w)),
                              ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          if (cycle.rotates) ...[
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                for (var w = 0; w < cycle.length; w++)
                  ButtonSegment(value: w, label: Text(S.weekName(w))),
              ],
              selected: {week},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _week = s.single),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                  Builder(
                    builder: (context) {
                      final day = plan.forWeekday(d, week: week);
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: day == null
                              ? theme.colorScheme.surfaceContainerHighest
                              : theme.colorScheme.primaryContainer,
                          child: Text(S.weekdaysShort[d - 1]),
                        ),
                        title: Text(S.weekdayName(d)),
                        subtitle: Text(
                          day == null
                              ? S.restDay
                              : '${day.name} · '
                                    '${S.exercisesCount(day.exercises.length)}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WorkoutDayEditor(
                              weekday: d,
                              week: week,
                              weekLabel: cycle.rotates
                                  ? S.weekName(week)
                                  : null,
                              initial: day,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Name and exercises of the workout on [weekday].
class WorkoutDayEditor extends ConsumerStatefulWidget {
  const WorkoutDayEditor({
    super.key,
    required this.weekday,
    this.week = 0,
    this.weekLabel,
    this.initial,
  });

  final int weekday;

  /// Cycle week (0 = A) and its label ("Tydzień B"), null without a cycle.
  final int week;
  final String? weekLabel;
  final WorkoutDay? initial;

  @override
  ConsumerState<WorkoutDayEditor> createState() => _WorkoutDayEditorState();
}

class _WorkoutDayEditorState extends ConsumerState<WorkoutDayEditor> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final List<Exercise> _exercises = [...?widget.initial?.exercises];
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.workoutNameRequired)));
      return;
    }
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(trainingControllerProvider)
          .saveDay(
            WorkoutDay(
              week: widget.week,
              weekday: widget.weekday,
              name: name,
              exercises: _exercises,
            ),
          );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text(S.planSaved)));
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }

  Future<void> _makeRestDay() async {
    final navigator = Navigator.of(context);
    await ref
        .read(trainingControllerProvider)
        .deleteDay(widget.weekday, week: widget.week);
    navigator.pop();
  }

  Future<void> _editExercise([int? index]) async {
    final result = await showDialog<Exercise>(
      context: context,
      builder: (_) =>
          _ExerciseDialog(initial: index == null ? null : _exercises[index]),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _exercises.add(result);
      } else {
        _exercises[index] = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.weekLabel == null
              ? S.weekdayName(widget.weekday)
              : '${S.weekdayName(widget.weekday)} · ${widget.weekLabel}',
        ),
        actions: [
          if (widget.initial != null)
            IconButton(
              tooltip: S.makeRestDay,
              icon: const Icon(Icons.self_improvement_rounded),
              onPressed: _makeRestDay,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text(S.save),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-exercise',
        icon: const Icon(Icons.add_rounded),
        label: const Text(S.addExercise),
        onPressed: () => _editExercise(),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _name,
                autofocus: widget.initial == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: S.workoutName,
                  hintText: S.workoutNameHint,
                ),
              ),
            ),
          ),
          if (_exercises.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  S.noExercisesYet,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 96),
              sliver: SliverReorderableList(
                itemCount: _exercises.length,
                onReorderItem: (from, to) => setState(
                  () => _exercises.insert(to, _exercises.removeAt(from)),
                ),
                itemBuilder: (context, i) {
                  final e = _exercises[i];
                  return Material(
                    key: ObjectKey(e),
                    color: Colors.transparent,
                    child: ListTile(
                      leading: ReorderableDragStartListener(
                        index: i,
                        child: const Icon(Icons.drag_indicator_rounded),
                      ),
                      title: Text(e.name),
                      subtitle: exerciseDetails(e).isEmpty
                          ? null
                          : Text(exerciseDetails(e)),
                      onTap: () => _editExercise(i),
                      trailing: IconButton(
                        tooltip: S.delete,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _exercises.removeAt(i)),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ExerciseDialog extends StatefulWidget {
  const _ExerciseDialog({this.initial});

  final Exercise? initial;

  @override
  State<_ExerciseDialog> createState() => _ExerciseDialogState();
}

class _ExerciseDialogState extends State<_ExerciseDialog> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _sets = TextEditingController(
    text: widget.initial?.sets?.toString(),
  );
  late final _reps = TextEditingController(text: widget.initial?.reps);
  late final _weight = TextEditingController(
    text: widget.initial?.weightKg?.toString().replaceAll('.', ','),
  );

  @override
  void dispose() {
    for (final c in [_name, _sets, _reps, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final sets = int.tryParse(_sets.text.trim());
    final reps = _reps.text.trim();
    final weight = parseNullableDouble(
      _weight.text.trim().replaceAll(',', '.'),
    );
    Navigator.of(context).pop(
      Exercise(
        id: widget.initial?.id,
        name: name,
        sets: sets != null && sets > 0 ? sets : null,
        reps: reps.isEmpty ? null : reps,
        weightKg: weight != null && weight > 0 ? weight : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? S.addExercise : S.editExercise),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: S.exerciseName,
                hintText: S.exerciseNameHint,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sets,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: S.sets),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _reps,
                    decoration: const InputDecoration(
                      labelText: S.reps,
                      hintText: '8–10',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: S.exerciseWeight,
                suffixText: 'kg',
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(S.save)),
      ],
    );
  }
}
