import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/presentation/diary_providers.dart';
import '../data/meal_plan_repository.dart';

final mealPlanRepositoryProvider = FutureProvider<MealPlanRepository>(
  (ref) async => MealPlanRepository(await ref.watch(databaseProvider.future)),
);

/// Bumped on every plan change; reminders listen to it to reschedule.
final mealPlanRevisionProvider = NotifierProvider<_Revision, int>(
  _Revision.new,
);

class _Revision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// The day selected in the planner (any day, also in the future).
final plannerDateProvider = NotifierProvider<PlannerDateNotifier, DateTime>(
  PlannerDateNotifier.new,
);

class PlannerDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(DateTime.now());

  void select(DateTime date) => state = dateOnly(date);
}

/// Planned items from [range.$1] to [range.$2] (inclusive), by date key.
final mealPlanRangeProvider = FutureProvider.autoDispose
    .family<Map<String, List<DiaryEntry>>, (DateTime, DateTime)>((
      ref,
      range,
    ) async {
      ref.watch(mealPlanRevisionProvider);
      final repository = await ref.watch(mealPlanRepositoryProvider.future);
      final items = await repository.itemsBetween(
        diaryDateKey(range.$1),
        diaryDateKey(range.$2),
      );
      final byDate = <String, List<DiaryEntry>>{};
      for (final item in items) {
        (byDate[item.date] ??= []).add(item);
      }
      return byDate;
    });

/// Planned items of one day.
final mealPlanDayProvider = FutureProvider.autoDispose
    .family<List<DiaryEntry>, DateTime>((ref, day) async {
      final byDate = await ref.watch(
        mealPlanRangeProvider((dateOnly(day), dateOnly(day))).future,
      );
      return byDate[diaryDateKey(day)] ?? const [];
    });

/// Write operations on the plan.
class MealPlanController {
  MealPlanController(this._ref);

  final Ref _ref;

  Future<MealPlanRepository> get _repository =>
      _ref.read(mealPlanRepositoryProvider.future);

  void _changed() => _ref.read(mealPlanRevisionProvider.notifier).bump();

  Future<void> add(DiaryEntry item) async {
    await (await _repository).add(item);
    _changed();
  }

  Future<void> addAll(List<DiaryEntry> items) async {
    if (items.isEmpty) return;
    await (await _repository).addAll(items);
    _changed();
  }

  Future<void> update(DiaryEntry item) async {
    await (await _repository).update(item);
    _changed();
  }

  Future<void> delete(int id) async {
    await (await _repository).delete(id);
    _changed();
  }

  Future<void> clearDay(DateTime day) async {
    await (await _repository).deleteDate(diaryDateKey(day));
    _changed();
  }

  /// Adds planned [items] to the diary on their day and removes them from
  /// the plan. Only for days up to today (the diary has no future days).
  Future<void> moveToDiary(List<DiaryEntry> items) async {
    final today = diaryDateKey(DateTime.now());
    final diary = _ref.read(diaryControllerProvider);
    final repository = await _repository;
    for (final item in items) {
      if (item.date.compareTo(today) > 0) continue;
      // The diary assigns its own id.
      await diary.add(item.copyWith(createdAt: DateTime.now()));
      await repository.delete(item.id!);
    }
    _changed();
  }
}

final mealPlanControllerProvider = Provider<MealPlanController>(
  MealPlanController.new,
);
