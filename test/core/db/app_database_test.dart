import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/app_database.dart';
import 'package:kesik/features/settings/data/data_maintenance.dart';

import '../../helpers/test_database.dart';

void main() {
  test('fresh database is created at the latest schema version', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);

    final version = await db.rawQuery('PRAGMA user_version');
    expect(version.single.values.single, schemaVersion);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = tables.map((r) => r['name']).toSet();
    expect(names, containsAll(['products', 'diary_entries']));
  });

  test('every table cleared by "delete all data" exists', () async {
    final db = await openTestDatabase();
    addTearDown(db.close);
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    expect(tables.map((r) => r['name']).toSet(), containsAll(userDataTables));
  });
}
