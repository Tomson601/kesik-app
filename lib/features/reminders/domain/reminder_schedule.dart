import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/meal_type.dart';
import '../../planner/domain/meal_plan_generator.dart';
import 'reminder_settings.dart';

/// A notification to show at [time] (local).
class Reminder {
  const Reminder({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime time;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.time == time &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, time, title, body);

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
List<Reminder> buildReminders(
  ReminderSettings settings, {
  required DateTime now,
  required List<MealType> meals,
  Map<String, List<DiaryEntry>> plan = const {},
  Set<MealType> loggedToday = const {},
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
  }
  return result..sort((a, b) => a.time.compareTo(b.time));
}
