import 'package:kesik/features/profile/data/profile_repository.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository([this.profile]);

  UserProfile? profile;

  @override
  Future<UserProfile?> load() async => profile;

  @override
  Future<void> save(UserProfile profile) async => this.profile = profile;
}
