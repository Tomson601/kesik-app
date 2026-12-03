import 'package:sqflite/sqflite.dart';

import '../domain/weight_entry.dart';

/// Body weight history in `weight_log` (one row per day).
class WeightRepository {
  WeightRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  static const _table = 'weight_log';

  /// Saves a measurement; a second one on the same day replaces the first.
  Future<void> save(WeightEntry entry) => _db.insert(_table, {
    'date': entry.date,
    'weight_kg': entry.kg,
    'created_at': _clock().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> delete(String date) =>
      _db.delete(_table, where: 'date = ?', whereArgs: [date]);

  /// Measurements from [from] to [to] (inclusive), oldest first.
  Future<List<WeightEntry>> between(String from, String to) async {
    final rows = await _db.query(
      _table,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [from, to],
      orderBy: 'date ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<WeightEntry?> latest() async {
    final rows = await _db.query(_table, orderBy: 'date DESC', limit: 1);
    return rows.isEmpty ? null : _fromRow(rows.single);
  }

  static WeightEntry _fromRow(Map<String, Object?> row) => WeightEntry(
    date: row['date']! as String,
    kg: (row['weight_kg']! as num).toDouble(),
  );
}
