import 'package:sqflite/sqflite.dart';

import '../domain/calendar_event.dart';

/// User calendar entries in `calendar_events`.
class CalendarRepository {
  CalendarRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  static const _table = 'calendar_events';

  /// Inserts a new event or updates the one with the same id.
  Future<CalendarEvent> save(CalendarEvent event) async {
    final row = _toRow(event);
    if (event.id == null) {
      final id = await _db.insert(_table, {
        ...row,
        'created_at': _clock().millisecondsSinceEpoch,
      });
      return event.copyWith(id: id);
    }
    await _db.update(_table, row, where: 'id = ?', whereArgs: [event.id]);
    return event;
  }

  Future<void> delete(int id) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [id]);

  /// Events that can occur from [from] to [to] (`yyyy-MM-dd`): single
  /// events in the range and repeating ones that start before its end.
  Future<List<CalendarEvent>> between(String from, String to) async {
    final rows = await _db.query(
      _table,
      where:
          "(repeat = 'none' AND date BETWEEN ? AND ?) "
          "OR (repeat != 'none' AND date <= ?)",
      whereArgs: [from, to, to],
      orderBy: 'date ASC, start_minute ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<CalendarEvent>> all() async {
    final rows = await _db.query(_table, orderBy: 'date ASC, start_minute ASC');
    return rows.map(_fromRow).toList();
  }

  static Map<String, Object?> _toRow(CalendarEvent e) => {
    'title': e.title,
    'notes': e.notes,
    'date': e.date,
    'start_minute': e.startMinute,
    'end_minute': e.allDay ? null : e.end,
    'color': e.color,
    'repeat': e.repeat.name,
    'remind_before': e.remindBefore,
  };

  static CalendarEvent _fromRow(Map<String, Object?> row) => CalendarEvent(
    id: row['id'] as int?,
    title: row['title']! as String,
    notes: row['notes'] as String?,
    date: row['date']! as String,
    startMinute: row['start_minute'] as int?,
    endMinute: row['end_minute'] as int?,
    color: row['color'] as int? ?? 0,
    repeat: EventRepeat.fromName(row['repeat'] as String?),
    remindBefore: row['remind_before'] as int?,
  );
}
