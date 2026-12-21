import '../../diary/domain/meal_type.dart';

/// Default reminder times in minutes after midnight.
const defaultMealReminderTimes = {
  MealType.breakfast: 8 * 60,
  MealType.lunch: 13 * 60,
  MealType.dinner: 18 * 60 + 30,
  MealType.snack: 16 * 60,
};

/// Intervals offered for water reminders, in minutes.
const waterIntervalChoices = [60, 90, 120, 180];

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
    this.water = false,
    this.waterFrom = 8 * 60,
    this.waterTo = 20 * 60,
    this.waterEvery = 120,
    this.creatine = false,
    this.creatineTime = 9 * 60,
    this.protein = false,
    this.proteinTime = 18 * 60,
    this.workout = false,
    this.workoutTime = 17 * 60,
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

  /// "Drink water" every [waterEvery] minutes from [waterFrom] to [waterTo],
  /// until the daily goal is reached.
  final bool water;
  final int waterFrom;
  final int waterTo;
  final int waterEvery;

  /// Daily creatine reminder, skipped once it is ticked off.
  final bool creatine;
  final int creatineTime;

  /// Daily protein check, skipped when the protein goal is reached.
  final bool protein;
  final int proteinTime;

  /// Reminder on days with a planned workout.
  final bool workout;
  final int workoutTime;

  /// Number of reminder kinds switched on.
  int get enabledCount => [
    meals,
    planTomorrow,
    weighIn,
    water,
    creatine,
    protein,
    workout,
  ].where((on) => on).length;

  bool get anyEnabled => enabledCount > 0;

  int mealTime(MealType meal) =>
      mealTimes[meal] ?? defaultMealReminderTimes[meal]!;

  ReminderSettings withMealTime(MealType meal, int minutes) =>
      copyWith(mealTimes: {...mealTimes, meal: minutes});

  /// Times of the water reminders in a day.
  List<int> get waterTimes => [
    for (var m = waterFrom; m <= waterTo; m += waterEvery) m,
  ];

  /// True when [next] turns on a reminder that is off here.
  bool enables(ReminderSettings next) =>
      (next.meals && !meals) ||
      (next.planTomorrow && !planTomorrow) ||
      (next.weighIn && !weighIn) ||
      (next.water && !water) ||
      (next.creatine && !creatine) ||
      (next.protein && !protein) ||
      (next.workout && !workout);

  static int _minutes(Object? value, int fallback) =>
      value is int && value >= 0 && value < 24 * 60 ? value : fallback;

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final times = json['mealTimes'] as Map? ?? const {};
    final weekday = json['weighInWeekday'];
    final every = json['waterEvery'];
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
      water: json['water'] == true,
      waterFrom: _minutes(json['waterFrom'], defaults.waterFrom),
      waterTo: _minutes(json['waterTo'], defaults.waterTo),
      waterEvery: every is int && waterIntervalChoices.contains(every)
          ? every
          : defaults.waterEvery,
      creatine: json['creatine'] == true,
      creatineTime: _minutes(json['creatineTime'], defaults.creatineTime),
      protein: json['protein'] == true,
      proteinTime: _minutes(json['proteinTime'], defaults.proteinTime),
      workout: json['workout'] == true,
      workoutTime: _minutes(json['workoutTime'], defaults.workoutTime),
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
    'water': water,
    'waterFrom': waterFrom,
    'waterTo': waterTo,
    'waterEvery': waterEvery,
    'creatine': creatine,
    'creatineTime': creatineTime,
    'protein': protein,
    'proteinTime': proteinTime,
    'workout': workout,
    'workoutTime': workoutTime,
  };

  ReminderSettings copyWith({
    bool? meals,
    Map<MealType, int>? mealTimes,
    bool? planTomorrow,
    int? planTime,
    bool? weighIn,
    int? weighInWeekday,
    int? weighInTime,
    bool? water,
    int? waterFrom,
    int? waterTo,
    int? waterEvery,
    bool? creatine,
    int? creatineTime,
    bool? protein,
    int? proteinTime,
    bool? workout,
    int? workoutTime,
  }) => ReminderSettings(
    meals: meals ?? this.meals,
    mealTimes: mealTimes ?? this.mealTimes,
    planTomorrow: planTomorrow ?? this.planTomorrow,
    planTime: planTime ?? this.planTime,
    weighIn: weighIn ?? this.weighIn,
    weighInWeekday: weighInWeekday ?? this.weighInWeekday,
    weighInTime: weighInTime ?? this.weighInTime,
    water: water ?? this.water,
    waterFrom: waterFrom ?? this.waterFrom,
    waterTo: waterTo ?? this.waterTo,
    waterEvery: waterEvery ?? this.waterEvery,
    creatine: creatine ?? this.creatine,
    creatineTime: creatineTime ?? this.creatineTime,
    protein: protein ?? this.protein,
    proteinTime: proteinTime ?? this.proteinTime,
    workout: workout ?? this.workout,
    workoutTime: workoutTime ?? this.workoutTime,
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
      other.weighInTime == weighInTime &&
      other.water == water &&
      other.waterFrom == waterFrom &&
      other.waterTo == waterTo &&
      other.waterEvery == waterEvery &&
      other.creatine == creatine &&
      other.creatineTime == creatineTime &&
      other.protein == protein &&
      other.proteinTime == proteinTime &&
      other.workout == workout &&
      other.workoutTime == workoutTime;

  @override
  int get hashCode => Object.hashAll([
    meals,
    Object.hashAll([for (final m in MealType.values) mealTime(m)]),
    planTomorrow,
    planTime,
    weighIn,
    weighInWeekday,
    weighInTime,
    water,
    waterFrom,
    waterTo,
    waterEvery,
    creatine,
    creatineTime,
    protein,
    proteinTime,
    workout,
    workoutTime,
  ]);
}
