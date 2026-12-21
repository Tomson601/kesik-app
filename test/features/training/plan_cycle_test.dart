import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/export/domain/ics.dart';
import 'package:kesik/features/training/data/training_repository.dart';
import 'package:kesik/features/training/domain/plan_text.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  group('TrainingCycle', () {
    // Monday 2026-12-07 is week A.
    final cycle = TrainingCycle(length: 2, anchor: DateTime(2026, 12, 7));

    test('weeks alternate every Monday, also before the anchor', () {
      expect(cycle.weekFor(DateTime(2026, 12, 7)), 0);
      expect(cycle.weekFor(DateTime(2026, 12, 13)), 0);
      expect(cycle.weekFor(DateTime(2026, 12, 14)), 1);
      expect(cycle.weekFor(DateTime(2026, 12, 21)), 0);
      expect(cycle.weekFor(DateTime(2026, 11, 30)), 1);
      expect(cycle.weekFor(DateTime(2026, 11, 23)), 0);
    });

    test('daylight saving changes do not shift the weeks', () {
      // Clocks change on 2027-03-28 and 2027-10-31 in Poland.
      final c = TrainingCycle(length: 3, anchor: DateTime(2027, 3, 22));
      expect(c.weekFor(DateTime(2027, 3, 29)), 1);
      expect(c.weekFor(DateTime(2027, 11, 1)), (32 % 3));
    });

    test('without a cycle every week is A', () {
      expect(TrainingCycle.none.weekFor(DateTime(2030)), 0);
      expect(const TrainingCycle(length: 2).weekFor(DateTime(2030)), 0);
    });

    test('this week can be set to any week', () {
      final today = DateTime(2026, 12, 23); // Wednesday
      final c = TrainingCycle.withCurrentWeek(3, 2, today);
      expect(c.weekFor(today), 2);
      expect(c.weekFor(DateTime(2026, 12, 28)), 0);
      expect(
        TrainingCycle.none.withLength(2, today).weekFor(today),
        0,
        reason: 'turning the cycle on makes this week A',
      );
      expect(c.withLength(2, today).anchor, c.anchor);
    });
  });

  group('WorkoutPlan with a cycle', () {
    final plan = WorkoutPlan(const [
      WorkoutDay(weekday: 1, name: 'Push A'),
      WorkoutDay(week: 1, weekday: 1, name: 'Push B'),
      WorkoutDay(week: 2, weekday: 3, name: 'Ukryty C'),
    ], cycle: TrainingCycle(length: 2, anchor: DateTime(2026, 12, 7)));

    test('picks the day of the week in the cycle', () {
      expect(plan.forDate(DateTime(2026, 12, 7))?.name, 'Push A');
      expect(plan.forDate(DateTime(2026, 12, 14))?.name, 'Push B');
      expect(plan.forDate(DateTime(2026, 12, 15)), isNull);
    });

    test('weeks beyond the cycle are kept but not used', () {
      expect(plan.days.map((d) => d.name), ['Push A', 'Push B']);
      expect(plan.allDays, hasLength(3));
      expect(plan.isEmpty, isFalse);
      expect(
        WorkoutPlan(const [WorkoutDay(week: 1, weekday: 1, name: 'B')]).isEmpty,
        isTrue,
      );
    });

    test('calendar export repeats each day every cycle', () {
      final ics = buildIcs(const [], plan: plan, now: DateTime(2026, 12, 21));
      // 2026-12-21 is week A, so B's Monday is the 28th.
      expect(ics, contains('DTSTART;VALUE=DATE:20261221'));
      expect(ics, contains('DTSTART;VALUE=DATE:20261228'));
      expect(ics, contains('RRULE:FREQ=WEEKLY;INTERVAL=2'));
      expect(ics, isNot(contains('Ukryty')));
    });
  });

  group('plan text', () {
    test('round trip keeps the plan and the cycle', () {
      final plan = WorkoutPlan(const [
        WorkoutDay(
          weekday: 1,
          name: 'Push',
          exercises: [
            Exercise(name: 'Wyciskanie', sets: 4, reps: '8-10', weightKg: 62.5),
            Exercise(name: 'Pompki', sets: 3),
            Exercise(name: 'Plank', reps: '45 s'),
            Exercise(name: 'Dipy'),
          ],
        ),
        WorkoutDay(
          week: 1,
          weekday: 5,
          name: 'Nogi',
          exercises: [Exercise(name: 'Przysiad', sets: 5, reps: '5')],
        ),
      ], cycle: const TrainingCycle(length: 2));
      final text = encodePlanText(plan);
      expect(text, contains('TYDZIEŃ B'));
      expect(text, contains('- Wyciskanie | 4 x 8-10 | 62,5 kg'));
      expect(text, contains('- Pompki | 3 serie'));
      expect(text, contains('- Plank | x 45 s'));
      expect(decodePlanText(text), plan);
    });

    test('without a cycle there are no week headers', () {
      final text = encodePlanText(
        const WorkoutPlan([WorkoutDay(weekday: 7, name: 'Spacer')]),
      );
      expect(text, contains('CYKL: 1'));
      expect(text, isNot(contains('TYDZIEŃ')));
      expect(text, contains('NIEDZIELA: Spacer'));
    });

    test('separators in names do not break the file', () {
      const plan = WorkoutPlan([
        WorkoutDay(
          weekday: 2,
          name: 'Góra | dół',
          exercises: [Exercise(name: 'A|B')],
        ),
      ]);
      final decoded = decodePlanText(encodePlanText(plan));
      expect(decoded.days.single.name, 'Góra / dół');
      expect(decoded.days.single.exercises.single.name, 'A/B');
    });

    test('hand-written files: case, Polish letters, short days, ×', () {
      final plan = decodePlanText('''
﻿# mój plan
pon: Push
  - wyciskanie | 4×8 | 60kg
  * pompki | 3
sroda:   Nogi
- przysiad | 5 x 5 | 100,5 kg

tydzien b
Pt: Pull
• podciąganie | x max
''');
      expect(plan.cycle.length, 2, reason: 'cycle inferred from week B');
      final [mon, wed, fri] = plan.days;
      expect((mon.week, mon.weekday, mon.name), (0, 1, 'Push'));
      expect(
        mon.exercises.first,
        const Exercise(name: 'wyciskanie', sets: 4, reps: '8', weightKg: 60),
      );
      expect(mon.exercises.last, const Exercise(name: 'pompki', sets: 3));
      expect(wed.exercises.single.weightKg, 100.5);
      expect((fri.week, fri.weekday), (1, 5));
      expect(fri.exercises.single.reps, 'max');
    });

    test('a day without a name gets a default one', () {
      final plan = decodePlanText('CZWARTEK:\n- bieg | x 30 min');
      expect(plan.days.single.name, 'Trening');
    });

    test('errors name the line', () {
      void expectError(String text, int line, String part) => expect(
        () => decodePlanText(text),
        throwsA(
          isA<PlanTextException>()
              .having((e) => e.line, 'line', line)
              .having((e) => e.message, 'message', contains(part)),
        ),
      );

      expectError('- przysiad', 1, 'przed nazwą dnia');
      expectError('PON: A\n\nPomiedziałek: B', 3, 'nieznany dzień');
      expectError('PON: A\nPON: B', 2, 'już był');
      expectError('PON: A\nzrób przysiady', 2, 'nie rozumiem');
      expectError('CYKL: 4\nPON: A', 1, 'od 1 do 3');
      expectError('TYDZIEŃ D\nPON: A', 1, 'nieznany tydzień');
      expectError('PON: A\n- | 3 x 5', 2, 'bez nazwy');
      expectError('# pusto\n', 0, 'żadnego dnia');
      expectError('CYKL: 1\nTYDZIEŃ B\nPON: A', 0, 'spoza cyklu');
    });
  });

  group('repository', () {
    late Database db;
    late TrainingRepository repository;

    setUp(() async {
      db = await openTestDatabase();
      repository = TrainingRepository(db);
    });
    tearDown(() => db.close());

    test('weeks are stored separately and the cycle is saved', () async {
      await repository.saveDay(const WorkoutDay(weekday: 1, name: 'A'));
      await repository.saveDay(
        const WorkoutDay(week: 1, weekday: 1, name: 'B'),
      );
      final cycle = TrainingCycle(length: 2, anchor: DateTime(2026, 12, 7));
      await repository.saveCycle(cycle);

      var plan = await repository.loadPlan();
      expect(plan.cycle, cycle);
      expect(plan.forWeekday(1)?.name, 'A');
      expect(plan.forWeekday(1, week: 1)?.name, 'B');

      await repository.deleteDay(1, week: 1);
      plan = await repository.loadPlan();
      expect(plan.forWeekday(1, week: 1), isNull);
      expect(plan.forWeekday(1)?.name, 'A');
    });

    test(
      'replacing the plan keeps ticks of exercises with the same name',
      () async {
        final saved = await repository.saveDay(
          const WorkoutDay(
            weekday: 1,
            name: 'Push',
            exercises: [
              Exercise(name: 'Wyciskanie'),
              Exercise(name: 'Pompki'),
            ],
          ),
        );
        final [bench, pushups] = saved.exercises;
        await repository.setChecked('2026-12-21', bench.id!, true);
        await repository.setChecked('2026-12-21', pushups.id!, true);

        await repository.replacePlan(
          decodePlanText('''
CYKL: 2
PON: Push nowy
- wyciskanie | 5 x 5
TYDZIEŃ B
PON: Inny
- Pompki
'''),
        );
        final plan = await repository.loadPlan();
        expect(plan.cycle.length, 2);
        final mon = plan.forWeekday(1)!;
        expect(mon.name, 'Push nowy');
        expect(mon.exercises.single.id, bench.id);
        expect(mon.exercises.single.sets, 5);
        // Push-ups moved to week B: a different day, so a new exercise.
        expect(
          plan.forWeekday(1, week: 1)!.exercises.single.id,
          isNot(pushups.id),
        );
        expect(await repository.checkedOn('2026-12-21'), {bench.id});
      },
    );
  });
}
