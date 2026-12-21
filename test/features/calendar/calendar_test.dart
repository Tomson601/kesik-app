import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/calendar/data/calendar_repository.dart';
import 'package:kesik/features/calendar/domain/calendar_day.dart';
import 'package:kesik/features/calendar/domain/calendar_event.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

CalendarEvent _timed(
  String title,
  int start,
  int end, {
  String date = '2026-12-21',
}) =>
    CalendarEvent(title: title, date: date, startMinute: start, endMinute: end);

void main() {
  group('CalendarEvent', () {
    test('json round trip', () {
      const e = CalendarEvent(
        id: 3,
        title: 'Dietetyk',
        notes: 'Wyniki krwi',
        date: '2026-12-22',
        startMinute: 600,
        endMinute: 660,
        color: 4,
        repeat: EventRepeat.monthly,
        remindBefore: 30,
      );
      expect(CalendarEvent.fromJson(e.toJson()), e);
    });

    test('end is at least 15 minutes after the start and at most midnight', () {
      expect(_timed('a', 600, 600).end, 615);
      expect(_timed('a', 600, 2000).end, minutesPerDay);
      expect(
        const CalendarEvent(
          title: 'a',
          date: '2026-12-21',
          startMinute: 60,
        ).end,
        120,
      );
      expect(
        const CalendarEvent(title: 'a', date: '2026-12-21').allDay,
        isTrue,
      );
    });

    test('copyWith can clear the time, reminder and notes', () {
      final e = _timed('a', 600, 660).copyWith(remindBefore: 10, notes: 'x');
      final cleared = e.copyWith(
        clearTime: true,
        clearReminder: true,
        clearNotes: true,
      );
      expect(cleared.allDay, isTrue);
      expect(cleared.endMinute, isNull);
      expect(cleared.remindBefore, isNull);
      expect(cleared.notes, isNull);
    });

    test('repeats', () {
      // Monday 2026-12-21.
      const base = CalendarEvent(title: 'x', date: '2026-12-21');
      expect(base.occursOn(DateTime(2026, 12, 21)), isTrue);
      expect(base.occursOn(DateTime(2026, 12, 28)), isFalse);

      final daily = base.copyWith(repeat: EventRepeat.daily);
      expect(daily.occursOn(DateTime(2026, 12, 20)), isFalse);
      expect(daily.occursOn(DateTime(2027, 3, 1)), isTrue);

      final weekly = base.copyWith(repeat: EventRepeat.weekly);
      expect(weekly.occursOn(DateTime(2026, 12, 28)), isTrue);
      expect(weekly.occursOn(DateTime(2026, 12, 29)), isFalse);
    });

    test('monthly on the 31st skips shorter months', () {
      const e = CalendarEvent(
        title: 'x',
        date: '2027-01-31',
        repeat: EventRepeat.monthly,
      );
      expect(e.occursOn(DateTime(2027, 2, 28)), isFalse);
      expect(e.occursOn(DateTime(2027, 3, 31)), isTrue);
    });

    test('yearly on 29 February only in leap years', () {
      const e = CalendarEvent(
        title: 'x',
        date: '2028-02-29',
        repeat: EventRepeat.yearly,
      );
      expect(e.occursOn(DateTime(2029, 2, 28)), isFalse);
      expect(e.occursOn(DateTime(2032, 2, 29)), isTrue);
    });

    test('reminder time', () {
      final day = DateTime(2026, 12, 24);
      expect(_timed('a', 600, 660).reminderTime(day), isNull);
      expect(
        _timed('a', 600, 660).copyWith(remindBefore: 30).reminderTime(day),
        DateTime(2026, 12, 24, 9, 30),
      );
      // All-day: relative to 9:00, a day before goes to the previous day.
      expect(
        const CalendarEvent(
          title: 'a',
          date: '2026-12-24',
          remindBefore: 24 * 60,
        ).reminderTime(day),
        DateTime(2026, 12, 23, 9),
      );
    });
  });

  test('occurrences are listed per day, all-day first then by time', () {
    final events = [
      _timed('Późno', 1000, 1060),
      const CalendarEvent(title: 'Urodziny', date: '2026-12-21'),
      _timed(
        'Rano',
        480,
        540,
        date: '2026-12-20',
      ).copyWith(repeat: EventRepeat.daily),
    ];
    final result = occurrencesBetween(
      events,
      DateTime(2026, 12, 19),
      DateTime(2026, 12, 22),
    );
    expect(result.keys, ['2026-12-20', '2026-12-21', '2026-12-22']);
    expect(
      [for (final o in result['2026-12-21']!) o.event.title],
      ['Urodziny', 'Rano', 'Późno'],
    );
    expect(result['2026-12-22']!.single.day, DateTime(2026, 12, 22));
  });

  group('layoutDay', () {
    test('separate events take the full width', () {
      final slots = layoutDay([_timed('a', 480, 540), _timed('b', 600, 660)]);
      expect(slots.map((s) => (s.column, s.columns)), [(0, 1), (0, 1)]);
    });

    test('overlapping events share the width', () {
      final a = _timed('a', 480, 600);
      final b = _timed('b', 510, 570);
      final c = _timed('c', 570, 630);
      final d = _timed('d', 700, 760);
      final slots = layoutDay([d, c, b, a]);
      expect(slots, [
        EventSlot(a, 0, 2),
        EventSlot(b, 1, 2),
        // c starts when b ends, so it reuses b's column.
        EventSlot(c, 1, 2),
        EventSlot(d, 0, 1),
      ]);
    });

    test('all-day events are left out', () {
      expect(
        layoutDay([const CalendarEvent(title: 'x', date: '2026-12-21')]),
        isEmpty,
      );
    });
  });

  test('calendar days include the planned workout and its progress', () {
    const plan = WorkoutPlan([
      WorkoutDay(
        weekday: DateTime.monday,
        name: 'Push',
        exercises: [
          Exercise(id: 1, name: 'Wyciskanie'),
          Exercise(id: 2, name: 'Pompki'),
        ],
      ),
    ]);
    final days = buildCalendarDays(
      from: DateTime(2026, 12, 21),
      to: DateTime(2026, 12, 22),
      occurrences: occurrencesBetween(
        [_timed('a', 600, 660, date: '2026-12-22')],
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 22),
      ),
      plan: plan,
      checks: {
        '2026-12-21': {1},
      },
    );
    expect(days, hasLength(2));
    expect(days[0].workout?.name, 'Push');
    expect(days[0].progress, const WorkoutProgress(done: 1, total: 2));
    expect(days[0].events, isEmpty);
    expect(days[1].workout, isNull);
    expect(days[1].timedEvents.single.title, 'a');
    expect(days[1].isEmpty, isFalse);
  });

  group('CalendarRepository', () {
    late Database db;
    late CalendarRepository repository;

    setUp(() async {
      db = await openTestDatabase();
      repository = CalendarRepository(db, clock: () => DateTime(2026, 12, 1));
    });
    tearDown(() => db.close());

    test('saves, updates and deletes', () async {
      final saved = await repository.save(_timed('Siłownia', 1020, 1110));
      expect(saved.id, isNotNull);
      await repository.save(saved.copyWith(title: 'Basen', color: 2));
      expect(await repository.all(), [
        saved.copyWith(title: 'Basen', color: 2),
      ]);
      await repository.delete(saved.id!);
      expect(await repository.all(), isEmpty);
    });

    test('range includes repeating events that started earlier', () async {
      await repository.save(_timed('Dziś', 600, 660));
      await repository.save(
        _timed(
          'Stary',
          600,
          660,
          date: '2026-11-02',
        ).copyWith(repeat: EventRepeat.weekly),
      );
      await repository.save(_timed('Dawno', 600, 660, date: '2026-11-02'));
      await repository.save(
        _timed(
          'Później',
          600,
          660,
          date: '2027-02-01',
        ).copyWith(repeat: EventRepeat.weekly),
      );
      final found = await repository.between('2026-12-01', '2026-12-31');
      expect(found.map((e) => e.title), unorderedEquals(['Dziś', 'Stary']));
    });

    test('all-day events keep no times', () async {
      final saved = await repository.save(
        const CalendarEvent(title: 'Wigilia', date: '2026-12-24', color: 1),
      );
      final loaded = (await repository.all()).single;
      expect(loaded, saved);
      expect(loaded.allDay, isTrue);
    });
  });
}
