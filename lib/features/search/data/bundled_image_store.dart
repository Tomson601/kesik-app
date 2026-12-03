import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/db/bundled_products_db.dart';

/// Product thumbnails (WebP) shipped with the app, split into [shards]
/// databases by `int(barcode) % shards`. A shard is copied out of the APK
/// the first time one of its images is needed.
class BundledImageStore {
  BundledImageStore({required this.shards, this._factory, this._loadAsset});

  final int shards;
  final DatabaseFactory? _factory;
  final AssetLoader? _loadAsset;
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
    for (final db in _open.values) {
      await (await db)?.close();
    }
    _open.clear();
  }

  Future<Database?> _openShard(int shard) async {
    try {
      return await openAssetDatabase(
        bundledImagesAsset(shard),
        bundledImagesFileName(bundledDbVersion, shard),
        factory: _factory,
        loadAsset: _loadAsset,
      );
    } catch (e) {
      // Image shards are optional (e.g. not built in a fresh clone).
      debugPrint('Image shard $shard unavailable: $e');
      return null;
    }
  }
}
