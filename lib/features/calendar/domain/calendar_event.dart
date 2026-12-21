import '../../diary/domain/diary_date.dart';

/// How an event repeats, counted from its first [CalendarEvent.date].
enum EventRepeat {
  none,
  daily,
  weekly,
  monthly,
  yearly;

  static EventRepeat fromName(String? name) =>
      values.firstWhere((r) => r.name == name, orElse: () => none);
}

/// Minutes in a day; event times are minutes after midnight, local time.
const minutesPerDay = 24 * 60;

/// Hour at which reminders of all-day events are shown.
const allDayReminderMinute = 9 * 60;

/// A user entry in the calendar. All-day when [startMinute] is null.
class CalendarEvent {
  const CalendarEvent({
    this.id,
    required this.title,
    this.notes,
    required this.date,
    this.startMinute,
    this.endMinute,
    this.color = 0,
    this.repeat = EventRepeat.none,
    this.remindBefore,
  });

  final int? id;
  final String title;
  final String? notes;

  /// First day, `yyyy-MM-dd`.
  final String date;

  /// Start and end in minutes after midnight; both null for all-day events.
  final int? startMinute;
  final int? endMinute;

  /// Index into the event colour palette.
  final int color;
  final EventRepeat repeat;

  /// Minutes before the start to remind; null for no reminder.
  final int? remindBefore;

  bool get allDay => startMinute == null;

  DateTime get firstDay => DateTime.parse(date);

  /// Start minute, or 0 for all-day events.
  int get start => startMinute ?? 0;

  /// End minute, at least 15 minutes after the start and at most midnight.
  int get end {
    if (allDay) return minutesPerDay;
    final e = endMinute ?? start + 60;
    final min = start + 15;
    return (e < min ? min : e).clamp(0, minutesPerDay);
  }

  /// Whether an occurrence falls on [day].
  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    final first = firstDay;
    if (d.isBefore(first)) return false;
    return switch (repeat) {
      EventRepeat.none => d == first,
      EventRepeat.daily => true,
      EventRepeat.weekly => d.weekday == first.weekday,
      // Like Google Calendar: months without that day are skipped.
      EventRepeat.monthly => d.day == first.day,
      EventRepeat.yearly => d.month == first.month && d.day == first.day,
    };
  }

  /// When to remind about the occurrence on [day], or null.
  DateTime? reminderTime(DateTime day) {
    final before = remindBefore;
    if (before == null) return null;
    final at = allDay ? allDayReminderMinute : start;
    return DateTime(day.year, day.month, day.day, 0, at - before);
  }

  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
    id: json['id'] as int?,
    title: json['title'] as String? ?? '',
    notes: json['notes'] as String?,
    date: json['date'] as String,
    startMinute: json['startMinute'] as int?,
    endMinute: json['endMinute'] as int?,
    color: json['color'] as int? ?? 0,
    repeat: EventRepeat.fromName(json['repeat'] as String?),
    remindBefore: json['remindBefore'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'date': date,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'color': color,
    'repeat': repeat.name,
    'remindBefore': remindBefore,
  };

  /// Copy; pass [clearTime] to make it all-day, [clearReminder] to drop the
  /// reminder and [clearNotes] to drop the notes.
  CalendarEvent copyWith({
    int? id,
    String? title,
    String? notes,
    String? date,
    int? startMinute,
    int? endMinute,
    int? color,
    EventRepeat? repeat,
    int? remindBefore,
    bool clearTime = false,
    bool clearReminder = false,
    bool clearNotes = false,
  }) => CalendarEvent(
    id: id ?? this.id,
    title: title ?? this.title,
    notes: clearNotes ? null : notes ?? this.notes,
    date: date ?? this.date,
    startMinute: clearTime ? null : startMinute ?? this.startMinute,
    endMinute: clearTime ? null : endMinute ?? this.endMinute,
    color: color ?? this.color,
    repeat: repeat ?? this.repeat,
    remindBefore: clearReminder ? null : remindBefore ?? this.remindBefore,
  );

  @override
  bool operator ==(Object other) =>
      other is CalendarEvent &&
      other.id == id &&
      other.title == title &&
      other.notes == notes &&
      other.date == date &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.color == color &&
      other.repeat == repeat &&
      other.remindBefore == remindBefore;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    notes,
    date,
    startMinute,
    endMinute,
    color,
    repeat,
    remindBefore,
  );

  @override
  String toString() => 'CalendarEvent($id, $title, $date)';
}

/// One occurrence of [event] on [day].
class EventOccurrence {
  const EventOccurrence(this.event, this.day);

  final CalendarEvent event;
  final DateTime day;

  @override
  bool operator ==(Object other) =>
      other is EventOccurrence && other.event == event && other.day == day;

  @override
  int get hashCode => Object.hash(event, day);
}

/// Occurrences from [from] to [to] (inclusive) by date key. Each day lists
/// all-day events first, then by start time and title.
Map<String, List<EventOccurrence>> occurrencesBetween(
  Iterable<CalendarEvent> events,
  DateTime from,
  DateTime to,
) {
  final result = <String, List<EventOccurrence>>{};
  final last = dateOnly(to);
  for (
    var day = dateOnly(from);
    !day.isAfter(last);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final list = [
      for (final e in events)
        if (e.occursOn(day)) EventOccurrence(e, day),
    ]..sort((a, b) => compareEvents(a.event, b.event));
    if (list.isNotEmpty) result[diaryDateKey(day)] = list;
  }
  return result;
}

/// Display order within a day.
int compareEvents(CalendarEvent a, CalendarEvent b) {
  if (a.allDay != b.allDay) return a.allDay ? -1 : 1;
  final byStart = a.start.compareTo(b.start);
  if (byStart != 0) return byStart;
  final byEnd = b.end.compareTo(a.end);
  if (byEnd != 0) return byEnd;
  return a.title.compareTo(b.title);
}

/// Where a timed event goes in a day column: [column] of [columns].
class EventSlot {
  const EventSlot(this.event, this.column, this.columns);

  final CalendarEvent event;
  final int column;
  final int columns;

  @override
  bool operator ==(Object other) =>
      other is EventSlot &&
      other.event == event &&
      other.column == column &&
      other.columns == columns;

  @override
  int get hashCode => Object.hash(event, column, columns);

  @override
  String toString() => 'EventSlot(${event.title}, $column/$columns)';
}

/// Places overlapping timed events side by side, as Google Calendar does:
/// each group of overlapping events is split into equal columns and every
/// event takes the first free column. All-day events are skipped.
List<EventSlot> layoutDay(Iterable<CalendarEvent> events) {
  final timed = events.where((e) => !e.allDay).toList()..sort(compareEvents);
  final result = <EventSlot>[];
  var group = <(CalendarEvent, int)>[];
  var columnEnds = <int>[];
  var groupEnd = -1;

  void flush() {
    for (final (event, column) in group) {
      result.add(EventSlot(event, column, columnEnds.length));
    }
    group = [];
    columnEnds = [];
  }

  for (final event in timed) {
    if (event.start >= groupEnd) flush();
    var column = columnEnds.indexWhere((end) => end <= event.start);
    if (column == -1) {
      column = columnEnds.length;
      columnEnds.add(event.end);
    } else {
      columnEnds[column] = event.end;
    }
    group.add((event, column));
    if (event.end > groupEnd) groupEnd = event.end;
  }
  flush();
  return result;
}
