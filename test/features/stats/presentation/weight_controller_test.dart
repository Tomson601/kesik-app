import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/database_provider.dart';
import 'package:kesik/features/profile/domain/goal_calculator.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';
import 'package:kesik/features/profile/presentation/profile_providers.dart';
import 'package:kesik/features/stats/data/weight_repository.dart';
import 'package:kesik/features/stats/presentation/stats_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../helpers/fake_profile_repository.dart';
import '../../../helpers/test_database.dart';

void main() {
  late Database db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  ProviderContainer container(FakeProfileRepository profiles) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        profileRepositoryProvider.overrideWith((ref) async => profiles),
        statsTodayProvider.overrideWithValue(DateTime(2026, 12, 3)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  UserProfile profileAt(double kg, GoalType goal) {
    final p = UserProfile(
      goal: goal,
      sex: Sex.male,
      birthYear: 1996,
      heightCm: 180,
      weightKg: kg,
    );
    return p.copyWith(goals: calculateGoals(p)?.goals);
  }

  test('saves the weight and proposes a recalculated goal', () async {
    final profiles = FakeProfileRepository(profileAt(90, GoalType.lose));
    final c = container(profiles);

    final update = await c.read(weightControllerProvider).save(80);
    expect(update, isNotNull);
    expect(update!.profile.goals!.kcal, lessThan(update.current.kcal));
    expect(profiles.profile!.weightKg, 80, reason: 'weight stored at once');
    expect(
      profiles.profile!.goals,
      update.current,
      reason: 'goal changes only when accepted',
    );
    expect((await WeightRepository(db).latest())!.date, '2026-12-03');

    await c.read(weightControllerProvider).applyGoalUpdate(update);
    expect(profiles.profile!.goals, update.profile.goals);
  });

  test('no proposal without a goal or a profile', () async {
    final noGoal = container(
      FakeProfileRepository(const UserProfile(goal: GoalType.none)),
    );
    expect(await noGoal.read(weightControllerProvider).save(75), isNull);

    final noProfile = container(FakeProfileRepository());
    expect(await noProfile.read(weightControllerProvider).save(75), isNull);
  });
}
