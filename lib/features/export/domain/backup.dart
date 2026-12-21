import 'dart:convert';

/// Marks a Kęsik backup file.
const backupFormat = 'kesik-backup';

/// Version of the file layout (not of the database schema).
const backupFormatVersion = 1;

/// Why a file cannot be restored.
enum BackupError {
  /// Not JSON or not a Kęsik backup.
  invalid,

  /// Made by a newer app version (newer database schema).
  newerVersion,
}

class BackupException implements Exception {
  const BackupException(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupException(${error.name})';
}

/// All user data: table name → rows (column → value).
class Backup {
  const Backup({
    required this.schemaVersion,
    required this.exportedAt,
    required this.tables,
  });

  final int schemaVersion;
  final DateTime exportedAt;
  final Map<String, List<Map<String, Object?>>> tables;

  int get rowCount => tables.values.fold(0, (sum, rows) => sum + rows.length);

  String encode() => const JsonEncoder.withIndent(' ').convert({
    'format': backupFormat,
    'formatVersion': backupFormatVersion,
    'schemaVersion': schemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'tables': tables,
  });

  /// Parses a backup file. Throws [BackupException] when it is not a
  /// backup or comes from a newer app ([maxSchemaVersion] is the schema of
  /// this app).
  static Backup decode(String text, {required int maxSchemaVersion}) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const BackupException(BackupError.invalid);
    }
    if (json is! Map ||
        json['format'] != backupFormat ||
        json['schemaVersion'] is! int ||
        json['tables'] is! Map) {
      throw const BackupException(BackupError.invalid);
    }
    final formatVersion = json['formatVersion'];
    final schema = json['schemaVersion'] as int;
    if ((formatVersion is int && formatVersion > backupFormatVersion) ||
        schema > maxSchemaVersion) {
      throw const BackupException(BackupError.newerVersion);
    }
    final tables = <String, List<Map<String, Object?>>>{};
    for (final MapEntry(:key, :value) in (json['tables'] as Map).entries) {
      if (key is! String || value is! List) {
        throw const BackupException(BackupError.invalid);
      }
      tables[key] = [
        for (final row in value)
          if (row is Map)
            {
              for (final MapEntry(key: column, :value) in row.entries)
                if (column is String && _isSqlValue(value)) column: value,
            }
          else
            throw const BackupException(BackupError.invalid),
      ];
    }
    return Backup(
      schemaVersion: schema,
      exportedAt:
          DateTime.tryParse(json['exportedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      tables: tables,
    );
  }

  static bool _isSqlValue(Object? v) =>
      v == null || v is num || v is String || v is bool;
}
