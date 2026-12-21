import 'package:sqflite/sqflite.dart';

import '../domain/tracking.dart';

/// Water (`water_log`) and supplements (`supplement_log`) by day.
///
/// Also used from the notification action isolate, so it only needs a
/// [Database].
class TrackingRepository {
  TrackingRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  Future<void> addWater(String date, int ml) => _db.insert('water_log', {
    'date': date,
    'ml': ml,
    'created_at': _clock().millisecondsSinceEpoch,
  });

  /// Removes the latest water entry of [date]; false when there is none.
  Future<bool> undoWater(String date) async {
    final rows = await _db.query(
      'water_log',
      columns: ['id'],
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return false;
    await _db.delete(
      'water_log',
      where: 'id = ?',
      whereArgs: [rows.single['id']],
    );
    return true;
  }

  Future<void> setTaken(String date, Supplement supplement, bool taken) => taken
      ? _db.insert('supplement_log', {
          'date': date,
          'supplement': supplement.name,
          'created_at': _clock().millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.ignore)
      : _db.delete(
          'supplement_log',
          where: 'date = ? AND supplement = ?',
          whereArgs: [date, supplement.name],
        );

  Future<DayTracking> forDate(String date) async =>
      (await between(date, date))[date] ?? DayTracking.empty;

  /// Days from [from] to [to] (inclusive) with any water or supplement.
  Future<Map<String, DayTracking>> between(String from, String to) async {
    final water = await _db.rawQuery(
      'SELECT date, SUM(ml) AS ml FROM water_log '
      'WHERE date BETWEEN ? AND ? GROUP BY date',
      [from, to],
    );
    final supplements = await _db.query(
      'supplement_log',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [from, to],
    );
    final ml = {
      for (final row in water)
        row['date']! as String: (row['ml']! as num).toInt(),
    };
    final taken = <String, Set<Supplement>>{};
    for (final row in supplements) {
      final s = Supplement.fromName(row['supplement'] as String?);
      if (s != null) (taken[row['date']! as String] ??= {}).add(s);
    }
    return {
      for (final date in {...ml.keys, ...taken.keys})
        date: DayTracking(
          waterMl: ml[date] ?? 0,
          supplements: taken[date] ?? const {},
        ),
    };
  }
}
