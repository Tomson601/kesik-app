import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/reminders/domain/reminder_schedule.dart';
import 'package:kesik/features/reminders/domain/reminder_settings.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';

DiaryEntry _planned(String date, MealType meal, String name, double kcal) =>
    DiaryEntry(
      productName: name,
      amount: 100,
      mealType: meal,
      date: date,
      createdAt: DateTime(2026, 12, 1),
      per100: Nutriments(kcal: kcal),
    );

void main() {
  group('ReminderSettings', () {
    test('off by default', () {
      expect(ReminderSettings.defaults.anyEnabled, isFalse);
      expect(AppSettings.defaults.reminders, ReminderSettings.defaults);
    });

    test('json round trip', () {
      final s = const ReminderSettings(
        meals: true,
        weighIn: true,
        weighInWeekday: DateTime.saturday,
        weighInTime: 9 * 60,
      ).withMealTime(MealType.lunch, 14 * 60 + 15);
      expect(ReminderSettings.fromJson(s.toJson()), s);
      expect(s.mealTime(MealType.lunch), 855);
      expect(s.mealTime(MealType.breakfast), 8 * 60);
    });

    test('bad stored values fall back to defaults', () {
      final s = ReminderSettings.fromJson({
        'meals': 'yes',
        'mealTimes': {'lunch': 5000, 'dinner': 'x'},
        'weighInWeekday': 9,
        'planTime': -1,
      });
      expect(s, ReminderSettings.defaults);
    });

    test('is saved with the app settings', () {
      final settings = AppSettings.defaults.copyWith(
        reminders: const ReminderSettings(planTomorrow: true),
      );
      final restored = AppSettings.fromJson(settings.toJson());
      expect(restored, settings);
      expect(restored.reminders.planTomorrow, isTrue);
      // Settings saved before reminders existed.
      expect(
        AppSettings.fromJson({'themeMode': 'dark'}).reminders,
        ReminderSettings.defaults,
      );
    });
  });

  group('buildReminders', () {
    // Thursday 3 Dec 2026, 12:00.
    final now = DateTime(2026, 12, 3, 12);

    test('nothing when everything is off', () {
      expect(
        buildReminders(
          ReminderSettings.defaults,
          now: now,
          meals: MealType.values,
        ),
        isEmpty,
      );
    });

    test('meal reminders for 7 days, only in the future', () {
      final reminders = buildReminders(
        const ReminderSettings(meals: true),
        now: now,
        meals: const [MealType.breakfast, MealType.lunch],
      );
      // Today only lunch (13:00) is still ahead, then 6 days x 2.
      expect(reminders, hasLength(1 + 6 * 2));
      expect(reminders.first.time, DateTime(2026, 12, 3, 13));
      expect(reminders.first.title, 'Pora na obiad');
      expect(reminders.every((r) => r.time.isAfter(now)), isTrue);
      expect(reminders.map((r) => r.id).toSet(), hasLength(reminders.length));
      final times = reminders.map((r) => r.time).toList();
      expect(times, [...times]..sort());
    });

    test('skips meals already logged today', () {
      final reminders = buildReminders(
        const ReminderSettings(meals: true),
        now: now,
        meals: const [MealType.lunch, MealType.dinner],
        loggedToday: {MealType.lunch},
        days: 1,
      );
      expect(reminders.single.title, 'Pora na kolację');
    });

    test('the text lists the planned dishes', () {
      final reminders = buildReminders(
        const ReminderSettings(meals: true),
        now: now,
        meals: const [MealType.lunch],
        plan: {
          '2026-12-03': [
            _planned('2026-12-03', MealType.lunch, 'Pierogi', 200),
            _planned('2026-12-03', MealType.lunch, 'Surówka', 50),
            _planned('2026-12-03', MealType.dinner, 'Kanapka', 300),
          ],
        },
        days: 2,
      );
      expect(reminders[0].body, 'W planie: Pierogi, Surówka (250 kcal)');
      expect(reminders[1].body, 'Nie zapomnij zapisać posiłku w Kęsiku.');
    });

    test('plan reminder only before days without a plan', () {
      final reminders = buildReminders(
        const ReminderSettings(planTomorrow: true),
        now: now,
        meals: MealType.values,
        plan: {
          '2026-12-04': [_planned('2026-12-04', MealType.lunch, 'Zupa', 50)],
        },
        days: 3,
      );
      // 3 Dec evening is skipped: 4 Dec is planned.
      expect(reminders.map((r) => r.time), [
        DateTime(2026, 12, 4, 20),
        DateTime(2026, 12, 5, 20),
      ]);
    });

    test('weigh-in once a week on the chosen day', () {
      final reminders = buildReminders(
        const ReminderSettings(
          weighIn: true,
          weighInWeekday: DateTime.monday,
          weighInTime: 7 * 60 + 30,
        ),
        now: now,
        meals: MealType.values,
      );
      expect(reminders.single.time, DateTime(2026, 12, 7, 7, 30));
      expect(reminders.single.title, 'Czas na ważenie');
    });

    test('weigh-in today is skipped when its time has passed', () {
      final reminders = buildReminders(
        const ReminderSettings(
          weighIn: true,
          weighInWeekday: DateTime.thursday,
        ),
        now: now,
        meals: MealType.values,
        days: 7,
      );
      expect(reminders, isEmpty);
    });
  });
}
