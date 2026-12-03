import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/profile/domain/goal_calculator.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';

final now = DateTime(2026, 6, 1);

UserProfile profile({
  GoalType goal = GoalType.lose,
  GoalPace pace = GoalPace.normal,
  Sex sex = Sex.male,
  int age = 30,
  double height = 180,
  double weight = 80,
  ActivityLevel activity = ActivityLevel.moderate,
}) => UserProfile(
  goal: goal,
  pace: pace,
  sex: sex,
  birthYear: now.year - age,
  heightCm: height,
  weightKg: weight,
  activity: activity,
);

void main() {
  group('basalMetabolicRate (Mifflin-St Jeor)', () {
    test('male', () {
      expect(
        basalMetabolicRate(sex: Sex.male, weightKg: 80, heightCm: 180, age: 30),
        1780,
      );
    });

    test('female', () {
      expect(
        basalMetabolicRate(
          sex: Sex.female,
          weightKg: 60,
          heightCm: 165,
          age: 25,
        ),
        closeTo(1345.25, 1e-9),
      );
    });

    test('unspecified is the average of both formulas', () {
      double bmr(Sex s) =>
          basalMetabolicRate(sex: s, weightKg: 70, heightCm: 170, age: 40);
      expect(bmr(Sex.unspecified), (bmr(Sex.male) + bmr(Sex.female)) / 2);
    });
  });

  test('weight loss: TDEE minus deficit, rounded to 10 kcal', () {
    final calc = calculateGoals(profile(), now: now)!;
    expect(calc.bmr, 1780);
    expect(calc.tdee, closeTo(2759, 1e-9));
    expect(calc.goals.kcal, 2260);
    expect(calc.clampedToMinimum, isFalse);
    // 2.0 g/kg protein, 25% fat, rest carbs.
    expect(calc.goals.protein, 160);
    expect(calc.goals.fat, 63);
    expect(calc.goals.carbs, 263);
  });

  test('macros add up to the energy target (±10 kcal)', () {
    for (final goal in [GoalType.lose, GoalType.maintain, GoalType.gain]) {
      final g = calculateGoals(profile(goal: goal), now: now)!.goals;
      final kcalFromMacros = g.protein * 4 + g.fat * 9 + g.carbs * 4;
      expect(kcalFromMacros, closeTo(g.kcal, 10), reason: goal.name);
    }
  });

  test('gain and maintain move the target as expected', () {
    final maintain = calculateGoals(
      profile(goal: GoalType.maintain),
      now: now,
    )!;
    final gainSlow = calculateGoals(
      profile(goal: GoalType.gain, pace: GoalPace.slow),
      now: now,
    )!;
    expect(maintain.goals.kcal, 2760);
    expect(gainSlow.goals.kcal, 3010);
  });

  test('target is raised to the safe minimum', () {
    final calc = calculateGoals(
      profile(
        sex: Sex.female,
        age: 25,
        height: 165,
        weight: 60,
        activity: ActivityLevel.sedentary,
      ),
      now: now,
    )!;
    expect(calc.clampedToMinimum, isTrue);
    expect(calc.goals.kcal, 1200);
    expect(calc.goals.carbs, greaterThanOrEqualTo(0));
  });

  test('protein is based on weight capped at BMI 27', () {
    final calc = calculateGoals(
      profile(weight: 140, height: 170, goal: GoalType.maintain),
      now: now,
    )!;
    // 27 * 1.7^2 = 78.03 kg reference -> 1.6 g/kg = 125 g.
    expect(calc.goals.protein, 125);
  });

  test('no goal or missing body data gives no targets', () {
    expect(calculateGoals(profile(goal: GoalType.none), now: now), isNull);
    expect(
      calculateGoals(const UserProfile(goal: GoalType.lose), now: now),
      isNull,
    );
  });
}
