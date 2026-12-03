import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/bundled_products_db.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/bundled_db.dart';

void main() {
  test('copies the asset once and opens it read-only', () async {
    sqfliteFfiInit();
    final factory = databaseFactoryFfiNoIsolate;
    final tmp = await Directory.systemTemp.createTemp('kesik_bundled');
    addTearDown(() => tmp.delete(recursive: true));

    // Build a small "asset" database file.
    final source = p.join(tmp.path, 'source.db');
    final src = await factory.openDatabase(
      source,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(bundledSchema),
      ),
    );
    await src.insert('products', {
      'barcode': '1',
      'name': 'Test',
      'search_text': 'test',
      'unit': 'g',
      'popularity': 0,
    });
    await src.close();
    final bytes = await File(source).readAsBytes();

    final dbDir = Directory(p.join(tmp.path, 'databases'))..createSync();
    await factory.setDatabasesPath(dbDir.path);
    var loads = 0;
    Future<ByteData> loadAsset(String _) async {
      loads++;
      return ByteData.sublistView(Uint8List.fromList(bytes));
    }

    final db = await openBundledProductsDb(
      factory: factory,
      loadAsset: loadAsset,
    );
    expect((await db.query('products')).single['name'], 'Test');
    await expectLater(
      db.insert('products', {'barcode': '2'}),
      throwsA(anything),
      reason: 'database is read-only',
    );
    await db.close();

    final again = await openBundledProductsDb(
      factory: factory,
      loadAsset: loadAsset,
    );
    await again.close();
    expect(loads, 1, reason: 'asset copied only on first open');
  });
}
