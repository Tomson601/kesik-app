import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/app_settings.dart';

/// Key-value preferences in the `app_settings` table.
class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;

  static const _table = 'app_settings';
  static const _themeKey = 'theme_mode';
  static const _hiddenMealsKey = 'hidden_meals';
  static const _remindersKey = 'reminders';
  static const _hydrationKey = 'hydration';

  Future<AppSettings> load() async {
    final rows = await _db.query(_table);
    final values = {
      for (final row in rows) row['key']! as String: row['value'] as String?,
    };
    return AppSettings.fromJson({
      'themeMode': values[_themeKey],
      'hiddenMeals': values[_hiddenMealsKey] == null
          ? null
          : jsonDecode(values[_hiddenMealsKey]!),
      'reminders': values[_remindersKey] == null
          ? null
          : jsonDecode(values[_remindersKey]!),
      'hydration': values[_hydrationKey] == null
          ? null
          : jsonDecode(values[_hydrationKey]!),
    });
  }

  Future<void> save(AppSettings settings) async {
    final json = settings.toJson();
    final batch = _db.batch();
    for (final (key, value) in [
      (_themeKey, json['themeMode'] as String),
      (_hiddenMealsKey, jsonEncode(json['hiddenMeals'])),
      (_remindersKey, jsonEncode(json['reminders'])),
      (_hydrationKey, jsonEncode(json['hydration'])),
    ]) {
      batch.insert(_table, {
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
