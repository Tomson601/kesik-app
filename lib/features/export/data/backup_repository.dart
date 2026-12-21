import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_database.dart';
import '../../../core/models/product_source.dart';
import '../../settings/data/data_maintenance.dart';
import '../domain/backup.dart';

/// Reads all user data into a [Backup] and restores one.
class BackupRepository {
  BackupRepository(
    this._db, {
    DateTime Function()? clock,
    bool Function(String path)? fileExists,
  }) : _clock = clock ?? DateTime.now,
       _fileExists = fileExists ?? ((path) => File(path).existsSync());

  final Database _db;
  final DateTime Function() _clock;
  final bool Function(String path) _fileExists;

  /// Every user table. Products downloaded from Open Food Facts are left
  /// out (they are only a cache); diary entries keep their own values.
  Future<Backup> export() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in userDataTables) {
      tables[table] = table == 'products'
          ? await _db.query(
              table,
              where: 'source != ?',
              whereArgs: [ProductSource.off.name],
            )
          : await _db.query(table);
    }
    return Backup(
      schemaVersion: schemaVersion,
      exportedAt: _clock(),
      tables: tables,
    );
  }

  /// Replaces all user data with [backup] in one transaction (nothing
  /// changes if it fails). Unknown tables and columns are skipped, so
  /// backups from older app versions work. Photos are not in the backup:
  /// paths to missing files are cleared.
  Future<void> restore(Backup backup) => _db.transaction((txn) async {
    for (final table in userDataTables) {
      await txn.delete(table);
    }
    for (final table in userDataTables) {
      final rows = backup.tables[table];
      if (rows == null || rows.isEmpty) continue;
      final columns = {
        for (final c in await txn.rawQuery('PRAGMA table_info($table)'))
          c['name']! as String,
      };
      final batch = txn.batch();
      for (final row in rows) {
        final values = <String, Object?>{
          for (final MapEntry(:key, :value) in row.entries)
            if (columns.contains(key))
              key: value is bool ? (value ? 1 : 0) : value,
        };
        if (values['photo_path'] case final String path
            when !_fileExists(path)) {
          values['photo_path'] = null;
        }
        if (values.isNotEmpty) {
          batch.insert(
            table,
            values,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      await batch.commit(noResult: true);
    }
  });
}
