import 'dart:math' as math;

import 'user_profile.dart';

/// Validation limits for body data entered in the onboarding.
abstract final class BodyLimits {
  static const minAge = 14;
  static const maxAge = 100;
  static const minHeight = 120.0;
  static const maxHeight = 230.0;
  static const minWeight = 30.0;
  static const maxWeight = 300.0;
}

class GoalCalculation {
  const GoalCalculation({
    required this.bmr,
    required this.tdee,
    required this.goals,
    required this.clampedToMinimum,
  });

  /// Basal metabolic rate (Mifflin-St Jeor), kcal/day.
  final double bmr;

  /// Total daily energy expenditure (BMR × activity), kcal/day.
  final double tdee;
  final DailyGoals goals;

  /// True when the target was raised to the safe minimum intake.
  final bool clampedToMinimum;
}

/// Mifflin-St Jeor. For [Sex.unspecified] the average of both formulas.
double basalMetabolicRate({
  required Sex sex,
  required double weightKg,
  required double heightCm,
  required int age,
}) {
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return base +
      switch (sex) {
        Sex.male => 5,
        Sex.female => -161,
        Sex.unspecified => -78,
      };
}

/// Lowest daily target the calculator suggests without medical supervision.
double minimumIntake(Sex sex) => sex == Sex.male ? 1500 : 1200;

/// Computes daily targets. Returns null for [GoalType.none] or when body
/// data is missing.
GoalCalculation? calculateGoals(UserProfile profile, {DateTime? now}) {
  final age = profile.ageAt(now ?? DateTime.now());
  final weight = profile.weightKg;
  final height = profile.heightCm;
  if (profile.goal == GoalType.none ||
      age == null ||
      weight == null ||
      height == null) {
    return null;
  }

  final bmr = basalMetabolicRate(
    sex: profile.sex,
    weightKg: weight,
    heightCm: height,
    age: age,
  );
  final tdee = bmr * profile.activity.factor;
  final adjustment = profile.pace.kcalPerDay;
  var target = switch (profile.goal) {
    GoalType.lose => tdee - adjustment,
    GoalType.gain => tdee + adjustment,
    GoalType.maintain || GoalType.none => tdee,
  };
  final minimum = minimumIntake(profile.sex);
  final clamped = target < minimum;
  if (clamped) target = minimum;
  final kcal = (target / 10).round() * 10.0;

  // Protein and fat minimums are based on a reference weight capped at
  // BMI 27, so they are not inflated for people with higher body fat.
  final heightM = height / 100;
  final referenceWeight = math.min(weight, 27 * heightM * heightM);
  final proteinPerKg = switch (profile.goal) {
    GoalType.lose => 2.0,
    GoalType.gain => 1.8,
    _ => 1.6,
  };
  final fatShare = profile.goal == GoalType.maintain ? 0.30 : 0.25;

  final protein = (referenceWeight * proteinPerKg).roundToDouble();
  final fat = math
      .max(kcal * fatShare / 9, referenceWeight * 0.6)
      .roundToDouble();
  final carbs = math.max(0, (kcal - protein * 4 - fat * 9) / 4).roundToDouble();

  return GoalCalculation(
    bmr: bmr,
    tdee: tdee,
    goals: DailyGoals(kcal: kcal, protein: protein, fat: fat, carbs: carbs),
    clampedToMinimum: clamped,
  );
}
