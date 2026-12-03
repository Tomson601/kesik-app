import '../../../core/models/json_utils.dart';

enum GoalType { lose, maintain, gain, none }

/// Daily energy deficit / surplus.
enum GoalPace {
  /// ~0.25 kg per week.
  slow(250),

  /// ~0.5 kg per week.
  normal(500);

  const GoalPace(this.kcalPerDay);
  final int kcalPerDay;
}

enum Sex { male, female, unspecified }

/// Physical activity level (PAL multiplier for BMR).
enum ActivityLevel {
  sedentary(1.2),
  light(1.375),
  moderate(1.55),
  active(1.725),
  veryActive(1.9);

  const ActivityLevel(this.factor);
  final double factor;
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((v) => v.name == name, orElse: () => fallback);

/// Daily nutrition targets.
class DailyGoals {
  const DailyGoals({
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
  });

  final double kcal;
  final double protein;
  final double fat;
  final double carbs;

  factory DailyGoals.fromJson(Map<String, dynamic> json) => DailyGoals(
    kcal: parseNullableDouble(json['kcal']) ?? 0,
    protein: parseNullableDouble(json['protein']) ?? 0,
    fat: parseNullableDouble(json['fat']) ?? 0,
    carbs: parseNullableDouble(json['carbs']) ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'kcal': kcal,
    'protein': protein,
    'fat': fat,
    'carbs': carbs,
  };

  DailyGoals copyWith({
    double? kcal,
    double? protein,
    double? fat,
    double? carbs,
  }) => DailyGoals(
    kcal: kcal ?? this.kcal,
    protein: protein ?? this.protein,
    fat: fat ?? this.fat,
    carbs: carbs ?? this.carbs,
  );

  @override
  bool operator ==(Object other) =>
      other is DailyGoals &&
      other.kcal == kcal &&
      other.protein == protein &&
      other.fat == fat &&
      other.carbs == carbs;

  @override
  int get hashCode => Object.hash(kcal, protein, fat, carbs);

  @override
  String toString() => 'DailyGoals($kcal kcal, P $protein, F $fat, C $carbs)';
}

/// What the user told us in the onboarding. Body data is optional when the
/// goal is [GoalType.none]; [goals] is null then as well.
class UserProfile {
  const UserProfile({
    required this.goal,
    this.pace = GoalPace.normal,
    this.sex = Sex.unspecified,
    this.birthYear,
    this.heightCm,
    this.weightKg,
    this.activity = ActivityLevel.light,
    this.goals,
  });

  final GoalType goal;
  final GoalPace pace;
  final Sex sex;
  final int? birthYear;
  final double? heightCm;
  final double? weightKg;
  final ActivityLevel activity;

  /// Accepted (possibly hand-edited) daily targets.
  final DailyGoals? goals;

  int? ageAt(DateTime now) => birthYear == null ? null : now.year - birthYear!;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    goal: _enumByName(GoalType.values, json['goal'], GoalType.none),
    pace: _enumByName(GoalPace.values, json['pace'], GoalPace.normal),
    sex: _enumByName(Sex.values, json['sex'], Sex.unspecified),
    birthYear: json['birthYear'] as int?,
    heightCm: parseNullableDouble(json['heightCm']),
    weightKg: parseNullableDouble(json['weightKg']),
    activity: _enumByName(
      ActivityLevel.values,
      json['activity'],
      ActivityLevel.light,
    ),
    goals: json['goals'] is Map<String, dynamic>
        ? DailyGoals.fromJson(json['goals'] as Map<String, dynamic>)
        : null,
  );

  Map<String, dynamic> toJson() => {
    'goal': goal.name,
    'pace': pace.name,
    'sex': sex.name,
    'birthYear': birthYear,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'activity': activity.name,
    'goals': goals?.toJson(),
  };

  UserProfile copyWith({
    GoalType? goal,
    GoalPace? pace,
    Sex? sex,
    int? birthYear,
    double? heightCm,
    double? weightKg,
    ActivityLevel? activity,
    DailyGoals? goals,
  }) => UserProfile(
    goal: goal ?? this.goal,
    pace: pace ?? this.pace,
    sex: sex ?? this.sex,
    birthYear: birthYear ?? this.birthYear,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    activity: activity ?? this.activity,
    goals: goals ?? this.goals,
  );

  /// Same profile without targets (used for "no goal").
  UserProfile withoutGoals() => UserProfile(
    goal: goal,
    pace: pace,
    sex: sex,
    birthYear: birthYear,
    heightCm: heightCm,
    weightKg: weightKg,
    activity: activity,
  );

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.goal == goal &&
      other.pace == pace &&
      other.sex == sex &&
      other.birthYear == birthYear &&
      other.heightCm == heightCm &&
      other.weightKg == weightKg &&
      other.activity == activity &&
      other.goals == goals;

  @override
  int get hashCode => Object.hash(
    goal,
    pace,
    sex,
    birthYear,
    heightCm,
    weightKg,
    activity,
    goals,
  );
}
