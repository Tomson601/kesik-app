import 'package:sqflite/sqflite.dart';

import '../../diary/domain/diary_date.dart';
import '../domain/workout.dart';

/// The workout plan (`workout_days`, `workout_exercises`, `workout_cycle`)
/// and ticked exercises by date (`workout_checks`).
class TrainingRepository {
  TrainingRepository(this._db);

  final Database _db;

  Future<WorkoutPlan> loadPlan() async {
    final days = await _db.query('workout_days');
    final exercises = await _db.query(
      'workout_exercises',
      orderBy: 'week ASC, weekday ASC, position ASC, id ASC',
    );
    final cycle = await _db.query('workout_cycle', limit: 1);
    final byDay = <(int, int), List<Exercise>>{};
    for (final row in exercises) {
      final key = (row['week']! as int, row['weekday']! as int);
      (byDay[key] ??= []).add(_exerciseFromRow(row));
    }
    return WorkoutPlan([
      for (final row in days)
        WorkoutDay(
          week: row['week']! as int,
          weekday: row['weekday']! as int,
          name: row['name']! as String,
          exercises:
              byDay[(row['week']! as int, row['weekday']! as int)] ?? const [],
        ),
    ], cycle: cycle.isEmpty ? TrainingCycle.none : _cycleFromRow(cycle.single));
  }

  Future<void> saveCycle(TrainingCycle cycle) => _saveCycle(_db, cycle);

  /// Saves [day] in place: existing exercises keep their ids (and so their
  /// ticks), new ones are added, missing ones are deleted with their ticks.
  Future<WorkoutDay> saveDay(WorkoutDay day) =>
      _db.transaction((txn) => _saveDay(txn, day));

  /// Makes [weekday] of cycle week [week] a rest day.
  Future<void> deleteDay(int weekday, {int week = 0}) =>
      _db.transaction((txn) async {
        final rows = await txn.query(
          'workout_exercises',
          columns: ['id'],
          where: 'week = ? AND weekday = ?',
          whereArgs: [week, weekday],
        );
        await _deleteExercises(txn, [for (final r in rows) r['id']! as int]);
        await txn.delete(
          'workout_days',
          where: 'week = ? AND weekday = ?',
          whereArgs: [week, weekday],
        );
      });

  /// Replaces the whole plan and cycle with [plan] (e.g. from a file).
  /// Exercises with the same name on the same day keep their ids, so their
  /// ticks stay; the others are deleted with their ticks.
  Future<void> replacePlan(WorkoutPlan plan) => _db.transaction((txn) async {
    final existing = await txn.query('workout_exercises');
    final free = <(int, int, String), List<int>>{};
    for (final row in existing) {
      final key = (
        row['week']! as int,
        row['weekday']! as int,
        _nameKey(row['name']! as String),
      );
      (free[key] ??= []).add(row['id']! as int);
    }
    final kept = <int>{};
    final days = <WorkoutDay>[];
    for (final day in plan.allDays) {
      final exercises = <Exercise>[];
      for (final e in day.exercises) {
        final ids = free[(day.week, day.weekday, _nameKey(e.name))];
        final id = ids == null || ids.isEmpty ? null : ids.removeAt(0);
        if (id != null) kept.add(id);
        exercises.add(
          Exercise(
            id: id,
            name: e.name,
            sets: e.sets,
            reps: e.reps,
            weightKg: e.weightKg,
          ),
        );
      }
      days.add(day.copyWith(exercises: exercises));
    }
    await _deleteExercises(txn, [
      for (final row in existing)
        if (!kept.contains(row['id'])) row['id']! as int,
    ]);
    await txn.delete('workout_days');
    for (final day in days) {
      await _saveDay(txn, day);
    }
    await _saveCycle(txn, plan.cycle);
  });

  static String _nameKey(String name) => name.trim().toLowerCase();

  Future<void> _saveCycle(DatabaseExecutor db, TrainingCycle cycle) =>
      db.insert('workout_cycle', {
        'id': 1,
        'length': cycle.length,
        'anchor': cycle.anchor == null ? null : diaryDateKey(cycle.anchor!),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<WorkoutDay> _saveDay(Transaction txn, WorkoutDay day) async {
    await txn.insert('workout_days', {
      'week': day.week,
      'weekday': day.weekday,
      'name': day.name,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    final existing = await txn.query(
      'workout_exercises',
      columns: ['id'],
      where: 'week = ? AND weekday = ?',
      whereArgs: [day.week, day.weekday],
    );
    final keep = {for (final e in day.exercises) e.id};
    await _deleteExercises(txn, [
      for (final row in existing)
        if (!keep.contains(row['id'])) row['id']! as int,
    ]);

    final saved = <Exercise>[];
    for (var i = 0; i < day.exercises.length; i++) {
      final e = day.exercises[i];
      final row = {
        'week': day.week,
        'weekday': day.weekday,
        'position': i,
        'name': e.name,
        'sets': e.sets,
        'reps': e.reps,
        'weight_kg': e.weightKg,
      };
      if (e.id == null) {
        saved.add(e.copyWith(id: await txn.insert('workout_exercises', row)));
      } else {
        await txn.update(
          'workout_exercises',
          row,
          where: 'id = ?',
          whereArgs: [e.id],
        );
        saved.add(e);
      }
    }
    return day.copyWith(exercises: saved);
  }

  Future<void> _deleteExercises(Transaction txn, List<int> ids) async {
    if (ids.isEmpty) return;
    final marks = List.filled(ids.length, '?').join(',');
    await txn.delete(
      'workout_checks',
      where: 'exercise_id IN ($marks)',
      whereArgs: ids,
    );
    await txn.delete(
      'workout_exercises',
      where: 'id IN ($marks)',
      whereArgs: ids,
    );
  }

  Future<void> setChecked(String date, int exerciseId, bool checked) => checked
      ? _db.insert('workout_checks', {
          'date': date,
          'exercise_id': exerciseId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore)
      : _db.delete(
          'workout_checks',
          where: 'date = ? AND exercise_id = ?',
          whereArgs: [date, exerciseId],
        );

  Future<Set<int>> checkedOn(String date) async =>
      (await checksBetween(date, date))[date] ?? {};

  /// Ticked exercise ids by date, from [from] to [to] (inclusive).
  Future<Map<String, Set<int>>> checksBetween(String from, String to) async {
    final rows = await _db.query(
      'workout_checks',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [from, to],
    );
    final result = <String, Set<int>>{};
    for (final row in rows) {
      (result[row['date']! as String] ??= {}).add(row['exercise_id']! as int);
    }
    return result;
  }

  static TrainingCycle _cycleFromRow(Map<String, Object?> row) {
    final length = (row['length'] as int? ?? 1).clamp(1, maxCycleLength);
    final anchor = DateTime.tryParse(row['anchor'] as String? ?? '');
    return TrainingCycle(length: length, anchor: anchor);
  }

  static Exercise _exerciseFromRow(Map<String, Object?> row) => Exercise(
    id: row['id'] as int?,
    name: row['name']! as String,
    sets: row['sets'] as int?,
    reps: row['reps'] as String?,
    weightKg: (row['weight_kg'] as num?)?.toDouble(),
  );
}
