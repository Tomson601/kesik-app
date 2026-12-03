import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../diary/domain/diary_date.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../planner/presentation/planner_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../data/reminder_service.dart';
import '../domain/reminder_schedule.dart';

final reminderServiceProvider = Provider<ReminderService>(
  (ref) => LocalReminderService(),
);

/// Keeps the scheduled notifications in line with the settings, the plan
/// and today's diary. Watched by the app root; never fails.
final reminderSyncProvider = FutureProvider<List<Reminder>>((ref) async {
  final settingsAsync = ref.watch(settingsProvider);
  if (!settingsAsync.hasValue) return const [];
  final settings = settingsAsync.requireValue;
  final service = ref.watch(reminderServiceProvider);
  try {
    final reminders = settings.reminders;
    var scheduled = const <Reminder>[];
    if (reminders.anyEnabled) {
      final now = DateTime.now();
      final today = dateOnly(now);
      final plan = await ref.watch(
        mealPlanRangeProvider((
          today,
          DateTime(today.year, today.month, today.day + reminderDays),
        )).future,
      );
      // Rebuilt when an entry is added or removed (the controller
      // invalidates this provider).
      ref.watch(diaryEntriesProvider);
      final diary = await ref.read(diaryRepositoryProvider.future);
      final todayEntries = await diary.entriesForDate(diaryDateKey(today));
      scheduled = buildReminders(
        reminders,
        now: now,
        meals: settings.visibleMeals,
        plan: plan,
        loggedToday: {for (final e in todayEntries) e.mealType},
      );
    }
    await service.schedule(scheduled);
    return scheduled;
  } catch (e) {
    debugPrint('Reminders not scheduled: $e');
    return const [];
  }
});
