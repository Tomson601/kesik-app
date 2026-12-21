import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../calendar/presentation/calendar_providers.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/nutrition_calc.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../planner/presentation/planner_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../tracking/presentation/tracking_providers.dart';
import '../../training/presentation/training_providers.dart';
import '../data/reminder_actions.dart';
import '../data/reminder_service.dart';
import '../domain/reminder_schedule.dart';

final reminderServiceProvider = Provider<ReminderService>((ref) {
  final service = LocalReminderService(
    onAction: (action, date) async => runReminderAction(
      await ref.read(databaseProvider.future),
      action,
      date,
    ),
  );
  // A button tapped while the app runs: show the new water / creatine.
  final subscription = service.actions.listen(
    (_) => ref.read(trackingControllerProvider).refresh(),
  );
  ref.onDispose(subscription.cancel);
  return service;
});

/// Keeps the scheduled notifications in line with the settings, the plan,
/// today's diary, water, workouts and calendar events. Watched by the app
/// root; never fails.
final reminderSyncProvider = FutureProvider<List<Reminder>>((ref) async {
  final settingsAsync = ref.watch(settingsProvider);
  if (!settingsAsync.hasValue) return const [];
  final settings = settingsAsync.requireValue;
  final service = ref.watch(reminderServiceProvider);
  try {
    final reminders = settings.reminders;
    final now = DateTime.now();
    final today = dateOnly(now);
    final todayKey = diaryDateKey(today);
    final events = await ref.watch(allCalendarEventsProvider.future);
    var scheduled = const <Reminder>[];
    if (reminders.anyEnabled || events.any((e) => e.remindBefore != null)) {
      final plan = reminders.meals || reminders.planTomorrow
          ? await ref.watch(
              mealPlanRangeProvider((
                today,
                DateTime(today.year, today.month, today.day + reminderDays),
              )).future,
            )
          : const <String, Never>{};
      // Rebuilt when an entry is added or removed (the controller
      // invalidates this provider).
      ref.watch(diaryEntriesProvider);
      final diary = await ref.read(diaryRepositoryProvider.future);
      final todayEntries = await diary.entriesForDate(todayKey);
      final tracked = await ref.watch(dayTrackingProvider(todayKey).future);
      final workouts = await ref.watch(workoutPlanProvider.future);
      final checked = await ref.watch(workoutChecksProvider(todayKey).future);
      scheduled = buildReminders(
        reminders,
        now: now,
        meals: settings.visibleMeals,
        plan: plan,
        loggedToday: {for (final e in todayEntries) e.mealType},
        hydration: settings.hydration,
        trackedToday: tracked,
        proteinToday: NutritionSummary.of(todayEntries).protein.value,
        proteinGoal: ref.watch(dailyGoalsProvider)?.protein,
        workouts: workouts,
        checkedToday: checked,
        events: events,
      );
    }
    await service.schedule(scheduled);
    return scheduled;
  } catch (e) {
    debugPrint('Reminders not scheduled: $e');
    return const [];
  }
});
