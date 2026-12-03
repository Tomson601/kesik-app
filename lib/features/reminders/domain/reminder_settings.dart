import '../../diary/domain/meal_type.dart';

/// Default reminder times in minutes after midnight.
const defaultMealReminderTimes = {
  MealType.breakfast: 8 * 60,
  MealType.lunch: 13 * 60,
  MealType.dinner: 18 * 60 + 30,
  MealType.snack: 16 * 60,
};

/// Which reminders the user wants and when. Times are minutes after
/// midnight, local time. Everything is off by default.
class ReminderSettings {
  const ReminderSettings({
    this.meals = false,
    this.mealTimes = defaultMealReminderTimes,
    this.planTomorrow = false,
    this.planTime = 20 * 60,
    this.weighIn = false,
    this.weighInWeekday = DateTime.monday,
    this.weighInTime = 7 * 60 + 30,
  });

  static const defaults = ReminderSettings();

  /// "Time for breakfast" etc., with the planned dishes when there are any.
  final bool meals;
  final Map<MealType, int> mealTimes;

  /// Evening reminder to plan tomorrow, only when tomorrow has no plan.
  final bool planTomorrow;
  final int planTime;

  /// Weekly reminder to weigh in.
  final bool weighIn;

  /// [DateTime.monday] .. [DateTime.sunday].
  final int weighInWeekday;
  final int weighInTime;

  bool get anyEnabled => meals || planTomorrow || weighIn;

  int mealTime(MealType meal) =>
      mealTimes[meal] ?? defaultMealReminderTimes[meal]!;

  ReminderSettings withMealTime(MealType meal, int minutes) =>
      copyWith(mealTimes: {...mealTimes, meal: minutes});

  static int _minutes(Object? value, int fallback) =>
      value is int && value >= 0 && value < 24 * 60 ? value : fallback;

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final times = json['mealTimes'] as Map? ?? const {};
    final weekday = json['weighInWeekday'];
    return ReminderSettings(
      meals: json['meals'] == true,
      mealTimes: {
        for (final meal in MealType.values)
          meal: _minutes(times[meal.name], defaultMealReminderTimes[meal]!),
      },
      planTomorrow: json['planTomorrow'] == true,
      planTime: _minutes(json['planTime'], defaults.planTime),
      weighIn: json['weighIn'] == true,
      weighInWeekday: weekday is int && weekday >= 1 && weekday <= 7
          ? weekday
          : defaults.weighInWeekday,
      weighInTime: _minutes(json['weighInTime'], defaults.weighInTime),
    );
  }

  Map<String, dynamic> toJson() => {
    'meals': meals,
    'mealTimes': {for (final m in MealType.values) m.name: mealTime(m)},
    'planTomorrow': planTomorrow,
    'planTime': planTime,
    'weighIn': weighIn,
    'weighInWeekday': weighInWeekday,
    'weighInTime': weighInTime,
  };

  ReminderSettings copyWith({
    bool? meals,
    Map<MealType, int>? mealTimes,
    bool? planTomorrow,
    int? planTime,
    bool? weighIn,
    int? weighInWeekday,
    int? weighInTime,
  }) => ReminderSettings(
    meals: meals ?? this.meals,
    mealTimes: mealTimes ?? this.mealTimes,
    planTomorrow: planTomorrow ?? this.planTomorrow,
    planTime: planTime ?? this.planTime,
    weighIn: weighIn ?? this.weighIn,
    weighInWeekday: weighInWeekday ?? this.weighInWeekday,
    weighInTime: weighInTime ?? this.weighInTime,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.meals == meals &&
      MealType.values.every((m) => other.mealTime(m) == mealTime(m)) &&
      other.planTomorrow == planTomorrow &&
      other.planTime == planTime &&
      other.weighIn == weighIn &&
      other.weighInWeekday == weighInWeekday &&
      other.weighInTime == weighInTime;

  @override
  int get hashCode => Object.hash(
    meals,
    Object.hashAll([for (final m in MealType.values) mealTime(m)]),
    planTomorrow,
    planTime,
    weighIn,
    weighInWeekday,
    weighInTime,
  );
}
