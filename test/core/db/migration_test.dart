import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('v1 database upgrades to the latest schema', () async {
    final dir = await Directory.systemTemp.createTemp('kesik_migration');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'kesik.db');
    final factory = databaseFactoryFfiNoIsolate;

    // Create a v1 database with some data.
    final v1 = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          for (final statement in migrations[0]) {
            await db.execute(statement);
          }
        },
      ),
    );
    await v1.insert('products', {
      'barcode': '590',
      'name': 'Old cache',
      'fetched_at': 0,
    });
    await v1.insert('diary_entries', {
      'product_name': 'Jogurt',
      'grams': 150,
      'meal_type': 'breakfast',
      'date': '2026-12-01',
      'created_at': 0,
    });
    await v1.close();

    final db = await openAppDatabase(factory: factory, path: path);
    addTearDown(db.close);

    final version = await db.rawQuery('PRAGMA user_version');
    expect(version.single.values.single, schemaVersion);

    // Product cache is cleared so products are re-fetched with units.
    expect(await db.query('products'), isEmpty);

    // Diary history survives, with the default unit.
    final entries = await db.query('diary_entries');
    expect(entries.single['product_name'], 'Jogurt');
    expect(entries.single['unit'], 'g');

    // New columns exist.
    await db.insert('products', {
      'barcode': '1',
      'unit': 'ml',
      'package_quantity': 500,
      'serving_quantity': 250,
      'fetched_at': 0,
    });
  });

  test(
    'v3 cache upgrades to v4 with products marked as Open Food Facts',
    () async {
      final dir = await Directory.systemTemp.createTemp('kesik_migration_v4');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'kesik.db');
      final factory = databaseFactoryFfiNoIsolate;

      final v3 = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) async {
            for (final statement in migrations.take(3).expand((m) => m)) {
              await db.execute(statement);
            }
          },
        ),
      );
      await v3.insert('products', {
        'barcode': '590',
        'name': 'Cached',
        'fetched_at': 0,
      });
      await v3.close();

      final db = await openAppDatabase(factory: factory, path: path);
      addTearDown(db.close);
      final rows = await db.query('products');
      expect(rows.single['name'], 'Cached', reason: 'cache is kept');
      expect(rows.single['source'], 'off');
      // v5 recipe tables exist.
      expect(await db.query('recipes'), isEmpty);
      expect(await db.query('recipe_items'), isEmpty);
    },
  );

  test('v10 workout plan becomes week A in v11, ticks kept', () async {
    final dir = await Directory.systemTemp.createTemp('kesik_migration_v11');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'kesik.db');
    final factory = databaseFactoryFfiNoIsolate;

    final v10 = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 10,
        onCreate: (db, _) async {
          for (final statement in migrations.take(10).expand((m) => m)) {
            await db.execute(statement);
          }
        },
      ),
    );
    await v10.insert('workout_days', {'weekday': 1, 'name': 'Push'});
    final id = await v10.insert('workout_exercises', {
      'weekday': 1,
      'position': 0,
      'name': 'Pompki',
    });
    await v10.insert('workout_checks', {
      'date': '2026-12-21',
      'exercise_id': id,
    });
    await v10.close();

    final db = await openAppDatabase(factory: factory, path: path);
    addTearDown(db.close);
    final days = await db.query('workout_days');
    expect(days.single, {'week': 0, 'weekday': 1, 'name': 'Push'});
    final exercises = await db.query('workout_exercises');
    expect(exercises.single['week'], 0);
    expect(exercises.single['id'], id);
    expect(await db.query('workout_checks'), hasLength(1));
    expect(await db.query('workout_cycle'), isEmpty);
    // The same weekday can now be planned for week B.
    await db.insert('workout_days', {'week': 1, 'weekday': 1, 'name': 'B'});
  });

  test(
    'v11 products, diary and plan get an empty stores column in v12',
    () async {
      final dir = await Directory.systemTemp.createTemp('kesik_migration_v12');
      addTearDown(() => dir.delete(recursive: true));
      final path = p.join(dir.path, 'kesik.db');
      final factory = databaseFactoryFfiNoIsolate;

      final v11 = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 11,
          onCreate: (db, _) async {
            for (final statement in migrations.take(11).expand((m) => m)) {
              await db.execute(statement);
            }
          },
        ),
      );
      await v11.insert('products', {
        'barcode': '1',
        'name': 'Kanapka',
        'fetched_at': 0,
      });
      await v11.insert('diary_entries', {
        'product_name': 'Kanapka',
        'grams': 100,
        'meal_type': 'lunch',
        'date': '2026-12-21',
        'created_at': 0,
      });
      await v11.close();

      final db = await openAppDatabase(factory: factory, path: path);
      addTearDown(db.close);
      expect((await db.query('products')).single['stores'], isNull);
      expect((await db.query('diary_entries')).single['stores'], isNull);
      await db.update('products', {'stores': 'zabka'});
      expect((await db.query('meal_plan')), isEmpty);
      await db.insert('meal_plan', {
        'product_name': 'Kanapka',
        'amount': 100,
        'meal_type': 'lunch',
        'date': '2026-12-22',
        'created_at': 0,
        'stores': 'zabka',
      });
    },
  );
}
