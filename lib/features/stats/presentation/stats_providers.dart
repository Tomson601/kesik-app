import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../profile/domain/goal_calculator.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/profile_providers.dart';
import '../data/weight_repository.dart';
import '../domain/stats.dart';
import '../domain/weight_entry.dart';

/// "Today" for statistics; overridable in tests.
final statsTodayProvider = Provider<DateTime>(
  (ref) => dateOnly(DateTime.now()),
);

class StatsRangeNotifier extends Notifier<StatsRange> {
  @override
  StatsRange build() => StatsRange.week;

  void select(StatsRange range) => state = range;
}

final statsRangeProvider = NotifierProvider<StatsRangeNotifier, StatsRange>(
  StatsRangeNotifier.new,
);

final statsProvider = FutureProvider.autoDispose<Stats>((ref) async {
  final range = ref.watch(statsRangeProvider);
  final today = ref.watch(statsTodayProvider);
  final goal = ref.watch(dailyGoalsProvider)?.kcal;
  final repository = await ref.watch(diaryRepositoryProvider.future);
  final from = range.startFor(today);
  final entries = await repository.entriesBetween(
    diaryDateKey(from),
    diaryDateKey(today),
  );
  return Stats.compute(entries: entries, from: from, to: today, kcalGoal: goal);
});

final streakProvider = FutureProvider.autoDispose<int>((ref) async {
  final repository = await ref.watch(diaryRepositoryProvider.future);
  return loggingStreak(
    await repository.loggedDates(),
    ref.watch(statsTodayProvider),
  );
});

final weightRepositoryProvider = FutureProvider<WeightRepository>(
  (ref) async => WeightRepository(await ref.watch(databaseProvider.future)),
);

/// Measurements in the selected range, oldest first.
final weightEntriesProvider = FutureProvider.autoDispose<List<WeightEntry>>((
  ref,
) async {
  final range = ref.watch(statsRangeProvider);
  final today = ref.watch(statsTodayProvider);
  final repository = await ref.watch(weightRepositoryProvider.future);
  return repository.between(
    diaryDateKey(range.startFor(today)),
    diaryDateKey(today),
  );
});

final latestWeightProvider = FutureProvider.autoDispose<WeightEntry?>((
  ref,
) async {
  final repository = await ref.watch(weightRepositoryProvider.future);
  return repository.latest();
});

/// A new daily goal proposed after a weight change.
class GoalUpdate {
  const GoalUpdate({required this.profile, required this.current});

  /// Profile with the new weight and recalculated goals.
  final UserProfile profile;
  final DailyGoals current;
}

class WeightController {
  WeightController(this._ref);

  final Ref _ref;

  /// Saves today's weight and stores it in the profile. Returns a proposed
  /// goal update when the user has a goal and the targets would change.
  Future<GoalUpdate?> save(double kg, {DateTime? date}) async {
    final DateTime day = date ?? _ref.read(statsTodayProvider);
    final repository = await _ref.read(weightRepositoryProvider.future);
    await repository.save(WeightEntry(date: diaryDateKey(day), kg: kg));
    _ref
      ..invalidate(weightEntriesProvider)
      ..invalidate(latestWeightProvider);

    final profile = await _ref.read(profileProvider.future);
    if (profile == null) return null;
    final withWeight = profile.copyWith(weightKg: kg);
    await _ref.read(profileProvider.notifier).save(withWeight);

    final current = profile.goals;
    final recalculated = calculateGoals(withWeight)?.goals;
    if (current == null ||
        recalculated == null ||
        profile.goal == GoalType.none ||
        recalculated.kcal == current.kcal) {
      return null;
    }
    return GoalUpdate(
      profile: withWeight.copyWith(goals: recalculated),
      current: current,
    );
  }

  Future<void> applyGoalUpdate(GoalUpdate update) =>
      _ref.read(profileProvider.notifier).save(update.profile);
}

final weightControllerProvider = Provider<WeightController>(
  WeightController.new,
);
