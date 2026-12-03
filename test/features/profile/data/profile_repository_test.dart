import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/profile/data/profile_repository.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';

import '../../../helpers/test_database.dart';

void main() {
  test('no profile before onboarding, then saves and overwrites', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final repo = ProfileRepository(db);

    expect(await repo.load(), isNull);

    const profile = UserProfile(
      goal: GoalType.lose,
      pace: GoalPace.slow,
      sex: Sex.female,
      birthYear: 1998,
      heightCm: 168,
      weightKg: 64.5,
      activity: ActivityLevel.moderate,
      goals: DailyGoals(kcal: 1850, protein: 120, fat: 55, carbs: 214),
    );
    await repo.save(profile);
    expect(await repo.load(), profile);

    const noGoal = UserProfile(goal: GoalType.none);
    await repo.save(noGoal);
    expect(await repo.load(), noGoal);
    expect((await db.query('user_profile')).length, 1);
  });

  test('UserProfile json round trip', () {
    const profile = UserProfile(
      goal: GoalType.gain,
      sex: Sex.male,
      birthYear: 2000,
      heightCm: 182,
      weightKg: 75,
      goals: DailyGoals(kcal: 3000, protein: 135, fat: 83, carbs: 425),
    );
    expect(UserProfile.fromJson(profile.toJson()), profile);
  });
}
