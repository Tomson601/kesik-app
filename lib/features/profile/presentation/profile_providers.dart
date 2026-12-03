import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../data/profile_repository.dart';
import '../domain/user_profile.dart';

final profileRepositoryProvider = FutureProvider<ProfileRepository>(
  (ref) async => ProfileRepository(await ref.watch(databaseProvider.future)),
);

/// The saved profile; null until the onboarding is completed.
class ProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final repository = await ref.watch(profileRepositoryProvider.future);
    return repository.load();
  }

  Future<void> save(UserProfile profile) async {
    final repository = await ref.read(profileRepositoryProvider.future);
    await repository.save(profile);
    state = AsyncData(profile);
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, UserProfile?>(
  ProfileNotifier.new,
);

/// Daily targets, or null when the user tracks without a goal.
final dailyGoalsProvider = Provider<DailyGoals?>(
  (ref) => ref.watch(profileProvider).value?.goals,
);
