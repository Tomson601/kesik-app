import 'package:sqflite/sqflite.dart';

import '../../../core/models/product_source.dart';

/// Tables with user data, cleared by [deleteAllData]. Add new tables here.
const userDataTables = [
  'diary_entries',
  'products',
  'recipes',
  'recipe_items',
  'user_profile',
  'app_settings',
  'weight_log',
  'meal_plan',
  'calendar_events',
  'water_log',
  'supplement_log',
  'workout_days',
  'workout_exercises',
  'workout_checks',
  'workout_cycle',
];

/// Removes products downloaded from Open Food Facts (they are fetched again
/// when needed). User products, recipes and the diary stay. Returns the
/// number of removed products.
Future<int> clearProductCache(Database db) => db.delete(
  'products',
  where: 'source = ?',
  whereArgs: [ProductSource.off.name],
);

/// Deletes everything the user entered; the app starts from onboarding.
Future<void> deleteAllData(Database db) async {
  final batch = db.batch();
  for (final table in userDataTables) {
    batch.delete(table);
  }
  await batch.commit(noResult: true);
}
