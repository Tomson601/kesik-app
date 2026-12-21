import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../diary/domain/diary_date.dart';
import '../data/training_repository.dart';
import '../domain/workout.dart';

final trainingRepositoryProvider = FutureProvider<TrainingRepository>(
  (ref) async => TrainingRepository(await ref.watch(databaseProvider.future)),
);

final workoutPlanProvider = FutureProvider<WorkoutPlan>((ref) async {
  final repository = await ref.watch(trainingRepositoryProvider.future);
  return repository.loadPlan();
});

/// Ticked exercise ids on a day (`yyyy-MM-dd`).
final workoutChecksProvider = FutureProvider.autoDispose
    .family<Set<int>, String>((ref, date) async {
      final repository = await ref.watch(trainingRepositoryProvider.future);
      return repository.checkedOn(date);
    });

/// Ticked exercise ids by date from the first to the second date.
final workoutChecksRangeProvider = FutureProvider.autoDispose
    .family<Map<String, Set<int>>, (String, String)>((ref, range) async {
      final repository = await ref.watch(trainingRepositoryProvider.future);
      return repository.checksBetween(range.$1, range.$2);
    });

/// The day shown on the training screen (date only; may be in the future).
class TrainingDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(DateTime.now());

  void select(DateTime date) => state = dateOnly(date);

  void shift(int days) =>
      state = DateTime(state.year, state.month, state.day + days);
}

final trainingDateProvider = NotifierProvider<TrainingDateNotifier, DateTime>(
  TrainingDateNotifier.new,
);

class TrainingController {
  TrainingController(this._ref);

  final Ref _ref;

  Future<WorkoutDay> saveDay(WorkoutDay day) async {
    final saved = await (await _repository()).saveDay(day);
    _refreshPlan();
    return saved;
  }

  Future<void> deleteDay(int weekday, {int week = 0}) async {
    await (await _repository()).deleteDay(weekday, week: week);
    _refreshPlan();
  }

  Future<void> saveCycle(TrainingCycle cycle) async {
    await (await _repository()).saveCycle(cycle);
    _refreshPlan();
  }

  /// Replaces the plan with [plan] (from a file). Keeps the current cycle
  /// anchor when there is one; otherwise this week becomes week A.
  Future<void> replacePlan(WorkoutPlan plan) async {
    final repository = await _repository();
    final current = (await repository.loadPlan()).cycle;
    final cycle = TrainingCycle(
      length: plan.cycle.length,
      anchor: current.anchor,
    ).withLength(plan.cycle.length, dateOnly(DateTime.now()));
    await repository.replacePlan(plan.copyWith(cycle: cycle));
    _refreshPlan();
  }

  Future<void> setChecked(String date, int exerciseId, bool checked) async {
    await (await _repository()).setChecked(date, exerciseId, checked);
    _ref
      ..invalidate(workoutChecksProvider)
      ..invalidate(workoutChecksRangeProvider);
  }

  void _refreshPlan() => _ref
    ..invalidate(workoutPlanProvider)
    ..invalidate(workoutChecksProvider)
    ..invalidate(workoutChecksRangeProvider);

  Future<TrainingRepository> _repository() =>
      _ref.read(trainingRepositoryProvider.future);
}

final trainingControllerProvider = Provider<TrainingController>(
  TrainingController.new,
);
