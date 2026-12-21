import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/meal_type.dart';
import '../../planner/domain/meal_plan_generator.dart';
import '../../tracking/domain/tracking.dart';
import '../../training/domain/workout.dart';
import 'reminder_settings.dart';

/// A button on a notification that does something without opening the app
/// (also from a paired smartwatch).
enum ReminderAction {
  /// Adds one glass of water to the reminder's day.
  addWater,

  /// Ticks off creatine on the reminder's day.
  takeCreatine;

  static ReminderAction? fromName(String? name) {
    for (final a in values) {
      if (a.name == name) return a;
    }
    return null;
  }
}

/// A notification to show at [time] (local).
class Reminder {
  const Reminder({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    this.action,
  });

  final int id;
  final DateTime time;
  final String title;
  final String body;
  final ReminderAction? action;

  /// Day the reminder belongs to (`yyyy-MM-dd`), passed to [action].
  String get date => diaryDateKey(time);

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.time == time &&
      other.title == title &&
      other.body == body &&
      other.action == action;

  @override
  int get hashCode => Object.hash(id, time, title, body, action);

  @override
  String toString() => 'Reminder($id, $time, $title)';
}

/// How many days ahead reminders are scheduled. They are rebuilt every time
/// the app starts and when the settings or the plan change.
const reminderDays = 7;

DateTime _at(DateTime day, int minutes) =>
    DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

/// The reminders for [days] days from [now], in time order.
///
/// [plan] holds planned items by date key (for the meal texts and for
/// "plan tomorrow", so it should cover one day more). Meals in
/// [loggedToday] already have diary entries today and are not reminded.
/// [trackedToday], [proteinToday] and [checkedToday] (ticked exercise ids)
/// skip today's water, creatine, protein and workout reminders once done.
/// [events] are the user's calendar events; each with a reminder gets one,
/// whatever the [settings].
List<Reminder> buildReminders(
  ReminderSettings settings, {
  required DateTime now,
  required List<MealType> meals,
  Map<String, List<DiaryEntry>> plan = const {},
  Set<MealType> loggedToday = const {},
  HydrationSettings hydration = HydrationSettings.defaults,
  DayTracking trackedToday = DayTracking.empty,
  double? proteinToday,
  double? proteinGoal,
  WorkoutPlan workouts = WorkoutPlan.empty,
  Set<int> checkedToday = const {},
  List<CalendarEvent> events = const [],
  int days = reminderDays,
}) {
  final today = dateOnly(now);
  final result = <Reminder>[];
  for (var d = 0; d < days; d++) {
    final day = DateTime(today.year, today.month, today.day + d);
    final planned = plan[diaryDateKey(day)] ?? const <DiaryEntry>[];

    if (settings.meals) {
      for (final meal in meals) {
        final time = _at(day, settings.mealTime(meal));
        if (!time.isAfter(now)) continue;
        if (d == 0 && loggedToday.contains(meal)) continue;
        final items = [
          for (final i in planned)
            if (i.mealType == meal) i,
        ];
        result.add(
          Reminder(
            id: 1000 + d * 10 + meal.index,
            time: time,
            title: S.mealReminderTitle(meal),
            body: items.isEmpty
                ? S.mealReminderBody
                : S.mealReminderPlanned(
                    [for (final i in items) i.productName].join(', '),
                    formatKcal(planTotal(items).kcal),
                  ),
          ),
        );
      }
    }

    if (settings.planTomorrow) {
      final time = _at(day, settings.planTime);
      final tomorrow = DateTime(day.year, day.month, day.day + 1);
      final tomorrowPlanned = plan[diaryDateKey(tomorrow)] ?? const [];
      if (time.isAfter(now) && tomorrowPlanned.isEmpty) {
        result.add(
          Reminder(
            id: 2000 + d,
            time: time,
            title: S.planReminderTitle,
            body: S.planReminderBody,
          ),
        );
      }
    }

    if (settings.weighIn && day.weekday == settings.weighInWeekday) {
      final time = _at(day, settings.weighInTime);
      if (time.isAfter(now)) {
        result.add(
          Reminder(
            id: 3000 + d,
            time: time,
            title: S.weighInReminderTitle,
            body: S.weighInReminderBody,
          ),
        );
      }
    }

    final waterDone = d == 0 && trackedToday.waterMl >= hydration.goalMl;
    if (settings.water && !waterDone) {
      final times = settings.waterTimes;
      for (var i = 0; i < times.length; i++) {
        final time = _at(day, times[i]);
        if (!time.isAfter(now)) continue;
        result.add(
          Reminder(
            id: 4000 + d * 50 + i,
            time: time,
            title: S.waterReminderTitle,
            body: S.waterReminderBody(hydration.glassMl, hydration.goalMl),
            action: ReminderAction.addWater,
          ),
        );
      }
    }

    final creatineDone = d == 0 && trackedToday.took(Supplement.creatine);
    if (settings.creatine && !creatineDone) {
      final time = _at(day, settings.creatineTime);
      if (time.isAfter(now)) {
        result.add(
          Reminder(
            id: 5000 + d,
            time: time,
            title: S.creatineReminderTitle,
            body: S.creatineReminderBody,
            action: ReminderAction.takeCreatine,
          ),
        );
      }
    }

    if (settings.protein) {
      final time = _at(day, settings.proteinTime);
      final eaten = d == 0 ? proteinToday ?? 0 : null;
      final missing = proteinGoal == null || eaten == null
          ? null
          : proteinGoal - eaten;
      if (time.isAfter(now) && (missing == null || missing > 0)) {
        result.add(
          Reminder(
            id: 5100 + d,
            time: time,
            title: S.proteinReminderTitle,
            body: missing != null
                ? S.proteinReminderMissing(formatGrams(missing))
                : proteinGoal != null
                ? S.proteinReminderGoal(formatGrams(proteinGoal))
                : S.proteinReminderBody,
          ),
        );
      }
    }

    final workout = workouts.forDate(day);
    if (settings.workout && workout != null) {
      final time = _at(day, settings.workoutTime);
      final done = d == 0 && WorkoutProgress.of(workout, checkedToday).complete;
      if (time.isAfter(now) && !done) {
        result.add(
          Reminder(
            id: 5200 + d,
            time: time,
            title: S.workoutReminderTitle(workout.name),
            body: S.workoutReminderBody(workout.exercises.length),
          ),
        );
      }
    }
  }

  // Event reminders can be a day or more before the event, so look further.
  final until = DateTime(today.year, today.month, today.day + days);
  final occurrences = occurrencesBetween(
    events.where((e) => e.remindBefore != null),
    today,
    DateTime(today.year, today.month, today.day + days + 7),
  );
  var eventId = 6000;
  for (final list in occurrences.values) {
    for (final o in list) {
      final time = o.event.reminderTime(o.day);
      if (time == null || !time.isAfter(now) || !time.isBefore(until)) {
        continue;
      }
      result.add(
        Reminder(
          id: eventId++,
          time: time,
          title: o.event.title,
          body: S.eventReminderBody(o.event, o.day, today),
        ),
      );
    }
  }
  return result..sort((a, b) => a.time.compareTo(b.time));
}
