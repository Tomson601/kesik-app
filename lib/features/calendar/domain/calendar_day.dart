import '../../diary/domain/diary_date.dart';
import '../../training/domain/workout.dart';
import 'calendar_event.dart';

/// What the calendar shows on one day: the user's events and the planned
/// workout with its progress.
class CalendarDay {
  const CalendarDay({
    required this.day,
    this.events = const [],
    this.workout,
    this.progress,
  });

  final DateTime day;
  final List<CalendarEvent> events;
  final WorkoutDay? workout;
  final WorkoutProgress? progress;

  bool get isEmpty => events.isEmpty && workout == null;

  List<CalendarEvent> get allDayEvents => [
    for (final e in events)
      if (e.allDay) e,
  ];

  List<CalendarEvent> get timedEvents => [
    for (final e in events)
      if (!e.allDay) e,
  ];
}

/// Calendar days from [from] to [to] (inclusive), every day included.
List<CalendarDay> buildCalendarDays({
  required DateTime from,
  required DateTime to,
  required Map<String, List<EventOccurrence>> occurrences,
  WorkoutPlan plan = WorkoutPlan.empty,
  Map<String, Set<int>> checks = const {},
}) {
  final result = <CalendarDay>[];
  final last = dateOnly(to);
  for (
    var day = dateOnly(from);
    !day.isAfter(last);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final key = diaryDateKey(day);
    final workout = plan.forDate(day);
    result.add(
      CalendarDay(
        day: day,
        events: [for (final o in occurrences[key] ?? const []) o.event],
        workout: workout,
        progress: workout == null
            ? null
            : WorkoutProgress.of(workout, checks[key] ?? const {}),
      ),
    );
  }
  return result;
}
