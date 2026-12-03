import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../core/db/bundled_products_db.dart';

/// Product thumbnails (WebP) from the optional offline image pack, split
/// into [shards] databases by `int(barcode) % shards`. The pack is
/// downloaded by the user (see ImagePackDownloader); a shard that is not on
/// the device simply yields no images.
class BundledImageStore {
  BundledImageStore({required this.shards, this._factory});

  final int shards;
  final DatabaseFactory? _factory;
  final _open = <int, Future<Database?>>{};

  Future<Uint8List?> imageFor(String barcode) async {
    final code = int.tryParse(barcode);
    if (shards <= 0 || code == null) return null;
    final db = await (_open[code % shards] ??= _openShard(code % shards));
    if (db == null) return null;
    final rows = await db.query(
      'images',
      columns: ['data'],
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.single['data'] as Uint8List?;
  }

  /// Closes the shards opened so far.
  Future<void> close() async {
    final open = [..._open.values];
    _open.clear();
    for (final db in open) {
      await (await db)?.close();
    }
  }

  Future<Database?> _openShard(int shard) async {
    final factory = _factory ?? databaseFactory;
    try {
      final path = p.join(
        await factory.getDatabasesPath(),
        bundledImagesFileName(bundledDbVersion, shard),
      );
      if (!await factory.databaseExists(path)) return null;
      return await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
    } catch (e) {
      debugPrint('Image shard $shard unavailable: $e');
      return null;
    }
  }
}
