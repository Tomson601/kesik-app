import 'package:sqflite/sqflite.dart';

import '../domain/user_profile.dart';

/// Stores the single user profile row (id = 1).
class ProfileRepository {
  ProfileRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  static const _table = 'user_profile';

  Future<UserProfile?> load() async {
    final rows = await _db.query(_table, where: 'id = 1', limit: 1);
    return rows.isEmpty ? null : profileFromRow(rows.single);
  }

  Future<void> save(UserProfile profile) => _db.insert(_table, {
    ...profileToRow(profile),
    'id': 1,
    'updated_at': _clock().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  static Map<String, Object?> profileToRow(UserProfile p) => {
    'goal': p.goal.name,
    'pace': p.pace.name,
    'sex': p.sex.name,
    'birth_year': p.birthYear,
    'height_cm': p.heightCm,
    'weight_kg': p.weightKg,
    'activity': p.activity.name,
    'kcal_goal': p.goals?.kcal,
    'protein_goal': p.goals?.protein,
    'fat_goal': p.goals?.fat,
    'carbs_goal': p.goals?.carbs,
  };

  static UserProfile profileFromRow(Map<String, Object?> row) {
    final kcal = (row['kcal_goal'] as num?)?.toDouble();
    return UserProfile.fromJson({
      'goal': row['goal'],
      'pace': row['pace'],
      'sex': row['sex'],
      'birthYear': row['birth_year'],
      'heightCm': row['height_cm'],
      'weightKg': row['weight_kg'],
      'activity': row['activity'],
      'goals': kcal == null
          ? null
          : {
              'kcal': kcal,
              'protein': row['protein_goal'],
              'fat': row['fat_goal'],
              'carbs': row['carbs_goal'],
            },
    });
  }
}
