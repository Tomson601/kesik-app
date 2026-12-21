import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kesik/features/calendar/domain/calendar_event.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/reminders/data/reminder_actions.dart';
import 'package:kesik/features/reminders/domain/reminder_schedule.dart';
import 'package:kesik/features/reminders/domain/reminder_settings.dart';
import 'package:kesik/features/settings/data/settings_repository.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';
import 'package:kesik/features/tracking/data/tracking_repository.dart';
import 'package:kesik/features/tracking/domain/tracking.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pl_PL'));

  // Thursday noon.
  final now = DateTime(2026, 12, 3, 12);

  List<Reminder> build(
    ReminderSettings settings, {
    DayTracking tracked = DayTracking.empty,
    double? proteinToday,
    double? proteinGoal,
    WorkoutPlan workouts = WorkoutPlan.empty,
    Set<int> checked = const {},
    List<CalendarEvent> events = const [],
    int days = 2,
  }) => buildReminders(
    settings,
    now: now,
    meals: MealType.values,
    trackedToday: tracked,
    proteinToday: proteinToday,
    proteinGoal: proteinGoal,
    workouts: workouts,
    checkedToday: checked,
    events: events,
    days: days,
  );

  group('settings', () {
    test('json round trip of the new reminders', () {
      const s = ReminderSettings(
        water: true,
        waterFrom: 9 * 60,
        waterTo: 21 * 60,
        waterEvery: 90,
        creatine: true,
        creatineTime: 7 * 60,
        protein: true,
        proteinTime: 19 * 60,
        workout: true,
        workoutTime: 16 * 60,
      );
      expect(ReminderSettings.fromJson(s.toJson()), s);
      expect(s.enabledCount, 4);
      expect(ReminderSettings.defaults.enables(s), isTrue);
      expect(s.enables(ReminderSettings.defaults), isFalse);
    });

    test('unknown water interval falls back to the default', () {
      expect(
        ReminderSettings.fromJson({'waterEvery': 7}).waterEvery,
        ReminderSettings.defaults.waterEvery,
      );
    });

    test('water times', () {
      const s = ReminderSettings(waterFrom: 8 * 60, waterTo: 12 * 60);
      expect(s.waterTimes, [480, 600, 720]);
    });
  });

  group('water', () {
    const settings = ReminderSettings(
      water: true,
      waterFrom: 8 * 60,
      waterTo: 16 * 60,
      waterEvery: 120,
    );

    test('every interval from now on, with the + glass button', () {
      final reminders = build(settings);
      // Today 14:00 and 16:00, tomorrow 8, 10, 12, 14, 16.
      expect(reminders, hasLength(7));
      expect(reminders.first.time, DateTime(2026, 12, 3, 14));
      expect(reminders.first.action, ReminderAction.addWater);
      expect(reminders.first.body, contains('250 ml'));
      expect(reminders.first.date, '2026-12-03');
      expect(reminders.map((r) => r.id).toSet(), hasLength(7));
    });

    test('none left today once the goal is reached', () {
      final reminders = build(
        settings,
        tracked: const DayTracking(waterMl: 2000),
      );
      expect(reminders.every((r) => r.time.day == 4), isTrue);
      expect(reminders, hasLength(5));
    });
  });

  group('creatine', () {
    const settings = ReminderSettings(creatine: true, creatineTime: 20 * 60);

    test('daily with the taken button', () {
      final reminders = build(settings);
      expect(reminders.map((r) => r.time), [
        DateTime(2026, 12, 3, 20),
        DateTime(2026, 12, 4, 20),
      ]);
      expect(reminders.first.action, ReminderAction.takeCreatine);
    });

    test('skipped today when already ticked off', () {
      final reminders = build(
        settings,
        tracked: const DayTracking(supplements: {Supplement.creatine}),
      );
      expect(reminders.single.time, DateTime(2026, 12, 4, 20));
    });
  });

  group('protein', () {
    const settings = ReminderSettings(protein: true, proteinTime: 18 * 60);

    test('today says how much is missing; later days show the goal', () {
      final reminders = build(settings, proteinToday: 90, proteinGoal: 130);
      expect(reminders.first.body, contains('40 g'));
      expect(reminders.last.body, contains('130 g'));
      expect(reminders.first.action, isNull);
    });

    test('skipped today when the goal is reached', () {
      final reminders = build(settings, proteinToday: 140, proteinGoal: 130);
      expect(reminders.single.time.day, 4);
    });

    test('generic text without a goal', () {
      final reminders = build(settings);
      expect(reminders, hasLength(2));
      expect(reminders.first.body, contains('Pamiętaj o białku'));
    });
  });

  group('workout', () {
    const settings = ReminderSettings(workout: true, workoutTime: 17 * 60);
    const plan = WorkoutPlan([
      WorkoutDay(
        weekday: DateTime.thursday,
        name: 'Nogi',
        exercises: [Exercise(id: 1, name: 'Przysiad')],
      ),
    ]);

    test('only on days with a workout', () {
      final reminders = build(settings, workouts: plan, days: 7);
      expect(reminders.single.title, 'Dziś trening: Nogi');
      expect(reminders.single.body, contains('1 ćwiczenie'));
    });

    test('skipped when everything is ticked', () {
      expect(build(settings, workouts: plan, checked: {1}), isEmpty);
    });
  });

  group('calendar events', () {
    test('remind before timed and all-day events, whatever the settings', () {
      final reminders = build(
        ReminderSettings.defaults,
        events: const [
          CalendarEvent(
            title: 'Dietetyk',
            date: '2026-12-04',
            startMinute: 600,
            endMinute: 660,
            remindBefore: 30,
          ),
          // A day before at 9:00 is in the past today: skipped.
          CalendarEvent(
            title: 'Urodziny',
            date: '2026-12-04',
            remindBefore: 1440,
          ),
          // Next week, a day before = still outside two days.
          CalendarEvent(
            title: 'Daleko',
            date: '2026-12-09',
            remindBefore: 1440,
          ),
          CalendarEvent(title: 'Bez', date: '2026-12-04', startMinute: 700),
        ],
      );
      expect(reminders.single.title, 'Dietetyk');
      expect(reminders.single.time, DateTime(2026, 12, 4, 9, 30));
      expect(reminders.single.body, 'Jutro, 10:00 – 11:00');
    });

    test('repeating events get a reminder per occurrence', () {
      final reminders = build(
        ReminderSettings.defaults,
        days: 7,
        events: const [
          CalendarEvent(
            title: 'Leki',
            date: '2026-11-01',
            startMinute: 21 * 60,
            repeat: EventRepeat.daily,
            remindBefore: 0,
          ),
        ],
      );
      expect(reminders, hasLength(7));
      expect(reminders.first.body, 'Dziś, 21:00 – 22:00');
      expect(reminders.map((r) => r.id).toSet(), hasLength(7));
    });
  });

  group('notification actions', () {
    late Database db;

    setUp(() async => db = await openTestDatabase());
    tearDown(() => db.close());

    test('a button response is parsed; a tap on the body is not', () {
      expect(
        parseReminderResponse(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: 'addWater',
            payload: '2026-12-03',
          ),
        ),
        (ReminderAction.addWater, '2026-12-03'),
      );
      expect(
        parseReminderResponse(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            payload: '2026-12-03',
          ),
        ),
        isNull,
      );
    });

    test('water uses the glass size; creatine is ticked off', () async {
      await SettingsRepository(db).save(
        AppSettings.defaults.copyWith(
          hydration: const HydrationSettings(glassMl: 330),
        ),
      );
      await runReminderAction(db, ReminderAction.addWater, '2026-12-03');
      await runReminderAction(db, ReminderAction.takeCreatine, '2026-12-03');
      final day = await TrackingRepository(db).forDate('2026-12-03');
      expect(day.waterMl, 330);
      expect(day.took(Supplement.creatine), isTrue);
    });
  });
}
