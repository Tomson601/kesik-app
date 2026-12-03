import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/bundled_products_db.dart';
import 'package:kesik/features/search/data/bundled_image_store.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/bundled_db.dart';

/// Creates a database file with [onCreate] and returns its bytes.
Future<Uint8List> databaseBytes(
  Directory dir,
  String name,
  Future<void> Function(Database db) onCreate,
) async {
  final path = p.join(dir.path, name);
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 1,
      singleInstance: false,
      onCreate: (db, _) => onCreate(db),
    ),
  );
  await db.close();
  return File(path).readAsBytes();
}

void main() {
  late Directory tmp;
  final factory = databaseFactoryFfiNoIsolate;

  setUp(() async {
    sqfliteFfiInit();
    tmp = await Directory.systemTemp.createTemp('kesik_bundled');
    final dbDir = Directory(p.join(tmp.path, 'databases'))..createSync();
    await factory.setDatabasesPath(dbDir.path);
  });

  tearDown(() => tmp.delete(recursive: true));

  test('copies the product asset once and opens it read-only', () async {
    final bytes = await databaseBytes(tmp, 'source.db', (db) async {
      await createBundledSchema(db);
      await db.insert('products', {
        'barcode': '1',
        'name': 'Test',
        'search_text': 'test',
        'search_lemmas': ' test ',
        'unit': 'g',
        'popularity': 0,
      });
    });

    var loads = 0;
    Future<ByteData> loadAsset(String asset) async {
      expect(asset, bundledDbAsset);
      loads++;
      return ByteData.sublistView(bytes);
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

  test('image store reads downloaded shards, missing ones yield null', () async {
    final image = Uint8List.fromList([1, 2, 3, 4]);
    // 2 shards: barcode 10 -> shard 0, barcode 11 -> shard 1 (not downloaded).
    final shard0 = await databaseBytes(tmp, 's0.db', (db) async {
      await db.execute(
        'CREATE TABLE images (barcode TEXT PRIMARY KEY, data BLOB NOT NULL)',
      );
      await db.insert('images', {'barcode': '10', 'data': image});
    });
    await factory.writeDatabaseBytes(
      p.join(
        await factory.getDatabasesPath(),
        bundledImagesFileName(bundledDbVersion, 0),
      ),
      shard0,
    );

    final store = BundledImageStore(shards: 2, factory: factory);
    addTearDown(store.close);
    expect(await store.imageFor('10'), image);
    expect(await store.imageFor('20'), isNull, reason: 'not in shard 0');
    expect(await store.imageFor('11'), isNull, reason: 'shard 1 missing');
    expect(await store.imageFor('not-a-number'), isNull);
  });

  test('image pack URL points at the release for the dataset version', () {
    expect(
      imagePackUrl(3).toString(),
      'https://github.com/Tomson601/kesik-app/releases/download/'
      'images-v$bundledDbVersion/products_pl_images_3.db',
    );
  });
}
