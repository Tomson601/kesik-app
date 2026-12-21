import 'dart:convert';

import '../../../core/strings.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../diary/domain/diary_date.dart';
import '../../training/domain/workout.dart';

/// An iCalendar (RFC 5545) file with the user's events and, optionally, the
/// weekly workouts as repeating all-day events from [now]. Google Calendar,
/// Outlook and the phone calendar can import it. Times are floating (local
/// time of whoever opens the file).
String buildIcs(
  List<CalendarEvent> events, {
  WorkoutPlan plan = WorkoutPlan.empty,
  required DateTime now,
}) {
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Kesik//Kesik//PL',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
  ];
  final stamp = _utcStamp(now);

  for (final e in events) {
    final day = e.firstDay;
    lines
      ..add('BEGIN:VEVENT')
      ..add('UID:event-${e.id ?? e.hashCode}@kesik')
      ..add('DTSTAMP:$stamp');
    if (e.allDay) {
      lines
        ..add('DTSTART;VALUE=DATE:${_date(day)}')
        ..add('DTEND;VALUE=DATE:${_date(_addDays(day, 1))}');
    } else {
      lines
        ..add('DTSTART:${_dateTime(day, e.start)}')
        ..add('DTEND:${_dateTime(day, e.end)}');
    }
    lines.add('SUMMARY:${escapeIcsText(e.title)}');
    if (e.notes case final notes? when notes.trim().isNotEmpty) {
      lines.add('DESCRIPTION:${escapeIcsText(notes)}');
    }
    if (_rrule(e.repeat) case final rule?) lines.add('RRULE:$rule');
    if (e.remindBefore case final before?) {
      // All-day reminders are relative to 9:00 in the app; in the file,
      // relative to midnight.
      final offset = e.allDay ? before - allDayReminderMinute : before;
      lines
        ..add('BEGIN:VALARM')
        ..add('ACTION:DISPLAY')
        ..add('DESCRIPTION:${escapeIcsText(e.title)}')
        ..add('TRIGGER:${_trigger(offset)}')
        ..add('END:VALARM');
    }
    lines.add('END:VEVENT');
  }

  final today = dateOnly(now);
  final interval = plan.cycle.length;
  for (final day in plan.days) {
    // First date on this weekday that falls in the day's cycle week.
    var first = _addDays(today, (day.weekday - today.weekday) % 7);
    while (plan.weekOf(first) != day.week) {
      first = _addDays(first, 7);
    }
    lines
      ..add('BEGIN:VEVENT')
      ..add('UID:workout-${weekLetter(day.week)}${day.weekday}@kesik')
      ..add('DTSTAMP:$stamp')
      ..add('DTSTART;VALUE=DATE:${_date(first)}')
      ..add('DTEND;VALUE=DATE:${_date(_addDays(first, 1))}')
      ..add('SUMMARY:${escapeIcsText(S.workoutEventTitle(day.name))}')
      ..add(
        interval > 1
            ? 'RRULE:FREQ=WEEKLY;INTERVAL=$interval'
            : 'RRULE:FREQ=WEEKLY',
      );
    if (day.exercises.isNotEmpty) {
      lines.add(
        'DESCRIPTION:${escapeIcsText([for (final e in day.exercises) e.name].join('\n'))}',
      );
    }
    lines.add('END:VEVENT');
  }

  lines.add('END:VCALENDAR');
  return '${lines.map(foldIcsLine).join('\r\n')}\r\n';
}

/// Escapes text values: backslash, `;`, `,` and line breaks.
String escapeIcsText(String text) => text
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll(RegExp(r'\r\n|\r|\n'), r'\n');

/// Folds a content line to at most 75 octets per line (UTF-8 characters
/// are never split); continuation lines start with a space.
String foldIcsLine(String line) {
  if (utf8.encode(line).length <= 75) return line;
  final out = StringBuffer();
  var count = 0;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (count + size > 75) {
      out.write('\r\n ');
      count = 1;
    }
    out.write(char);
    count += size;
  }
  return out.toString();
}

String? _rrule(EventRepeat repeat) => switch (repeat) {
  EventRepeat.none => null,
  EventRepeat.daily => 'FREQ=DAILY',
  EventRepeat.weekly => 'FREQ=WEEKLY',
  EventRepeat.monthly => 'FREQ=MONTHLY',
  EventRepeat.yearly => 'FREQ=YEARLY',
};

/// `-PT30M`, `-P1DT0H0M` style; positive offsets are before the start.
String _trigger(int minutesBefore) {
  final sign = minutesBefore >= 0 ? '-' : '';
  final m = minutesBefore.abs();
  final days = m ~/ minutesPerDay;
  final hours = (m % minutesPerDay) ~/ 60;
  final minutes = m % 60;
  final time = 'T${hours}H${minutes}M';
  return days > 0 ? '${sign}P${days}D$time' : '${sign}P$time';
}

DateTime _addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

String _two(int v) => v.toString().padLeft(2, '0');

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}${_two(d.month)}${_two(d.day)}';

/// Local floating time; minute 1440 is midnight of the next day.
String _dateTime(DateTime day, int minute) {
  final d = _addDays(day, minute ~/ minutesPerDay);
  final m = minute % minutesPerDay;
  return '${_date(d)}T${_two(m ~/ 60)}${_two(m % 60)}00';
}

String _utcStamp(DateTime t) {
  final u = t.toUtc();
  return '${_date(u)}T${_two(u.hour)}${_two(u.minute)}${_two(u.second)}Z';
}
