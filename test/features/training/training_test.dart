import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/training/data/training_repository.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:kesik/features/training/presentation/workout_checklist.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  test('workout day json round trip', () {
    const day = WorkoutDay(
      weekday: DateTime.friday,
      name: 'Nogi',
      exercises: [
        Exercise(id: 1, name: 'Przysiad', sets: 4, reps: '8–10', weightKg: 80),
        Exercise(name: 'Plank', reps: '45 s'),
      ],
    );
    expect(WorkoutDay.fromJson(day.toJson()), day);
  });

  test('progress ignores ticks of removed exercises', () {
    const day = WorkoutDay(
      weekday: 1,
      name: 'A',
      exercises: [
        Exercise(id: 1, name: 'a'),
        Exercise(id: 2, name: 'b'),
      ],
    );
    expect(
      WorkoutProgress.of(day, {1, 99}),
      const WorkoutProgress(done: 1, total: 2),
    );
    expect(WorkoutProgress.of(day, {1, 2}).complete, isTrue);
    expect(
      WorkoutProgress.of(const WorkoutDay(weekday: 1, name: 'A'), {}).complete,
      isFalse,
    );
  });

  test('exercise details', () {
    expect(
      exerciseDetails(
        const Exercise(name: 'x', sets: 4, reps: '8–10', weightKg: 62.5),
      ),
      '4 × 8–10 · 62,5 kg',
    );
    expect(exerciseDetails(const Exercise(name: 'x', sets: 3)), '3 serie');
    expect(exerciseDetails(const Exercise(name: 'x', reps: '30 s')), '30 s');
    expect(exerciseDetails(const Exercise(name: 'x')), '');
  });

  group('TrainingRepository', () {
    late Database db;
    late TrainingRepository repository;

    setUp(() async {
      db = await openTestDatabase();
      repository = TrainingRepository(db);
    });
    tearDown(() => db.close());

    test('saves a day and loads the plan in order', () async {
      final saved = await repository.saveDay(
        const WorkoutDay(
          weekday: DateTime.monday,
          name: 'Push',
          exercises: [
            Exercise(name: 'Wyciskanie', sets: 4, reps: '6'),
            Exercise(name: 'Pompki'),
          ],
        ),
      );
      expect(saved.exercises.every((e) => e.id != null), isTrue);
      final plan = await repository.loadPlan();
      expect(plan.forWeekday(DateTime.monday), saved);
      expect(plan.forDate(DateTime(2026, 12, 21))?.name, 'Push');
      expect(plan.forWeekday(DateTime.tuesday), isNull);
    });

    test('editing keeps ticks; removed exercises lose theirs', () async {
      final saved = await repository.saveDay(
        const WorkoutDay(
          weekday: 1,
          name: 'Push',
          exercises: [
            Exercise(name: 'a'),
            Exercise(name: 'b'),
          ],
        ),
      );
      final [a, b] = saved.exercises;
      await repository.setChecked('2026-12-21', a.id!, true);
      await repository.setChecked('2026-12-21', b.id!, true);

      // Rename a, drop b, add c at the top.
      await repository.saveDay(
        saved.copyWith(
          name: 'Push A',
          exercises: [
            const Exercise(name: 'c'),
            a.copyWith(name: 'a2'),
          ],
        ),
      );
      final day = (await repository.loadPlan()).forWeekday(1)!;
      expect(day.exercises.map((e) => e.name), ['c', 'a2']);
      expect(day.exercises[1].id, a.id);
      expect(await repository.checkedOn('2026-12-21'), {a.id});
    });

    test('ticks by date and rest days', () async {
      final saved = await repository.saveDay(
        const WorkoutDay(
          weekday: 3,
          name: 'Full',
          exercises: [Exercise(name: 'a')],
        ),
      );
      final id = saved.exercises.single.id!;
      await repository.setChecked('2026-12-23', id, true);
      await repository.setChecked('2026-12-23', id, true);
      await repository.setChecked('2026-12-30', id, true);
      expect(await repository.checksBetween('2026-12-01', '2026-12-31'), {
        '2026-12-23': {id},
        '2026-12-30': {id},
      });
      await repository.setChecked('2026-12-30', id, false);
      expect(await repository.checkedOn('2026-12-30'), isEmpty);

      await repository.deleteDay(3);
      expect((await repository.loadPlan()).isEmpty, isTrue);
      expect(await repository.checkedOn('2026-12-23'), isEmpty);
    });
  });
}
