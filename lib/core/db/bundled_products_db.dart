import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Version of the bundled databases in assets/db. Bump together with
/// DATASET_VERSION in tool/product_db/build_product_db.py so the new files
/// get copied and the old ones removed.
const bundledDbVersion = 3;
const bundledDbAsset = 'assets/db/products_pl.db';

/// Version of the optional image pack. Images are looked up by barcode, so a
/// pack stays valid across dataset versions; bump only when the pack is
/// rebuilt (tool/product_db/build_images_db.py) and published as a new
/// release. Its shard count comes from the bundled DB (`image_shards`).
const imagePackVersion = 2;

/// Highest number of image shards cleaned up from older versions.
const _maxOldShards = 16;

String bundledDbFileName(int version) => 'products_pl_v$version.db';

/// GitHub repository whose releases host the optional image pack.
const imagePackRepository = 'Tomson601/kesik-app';

/// Release tag holding the image shards for [imagePackVersion].
const imagePackTag = 'images-v$imagePackVersion';

/// Name of image shard [shard] as built by tool/product_db/build_images_db.py
/// and uploaded to the [imagePackTag] release.
String imagePackAssetName(int shard) => 'products_pl_images_$shard.db';

/// Download URL of image shard [shard].
Uri imagePackUrl(int shard) => Uri.https(
  'github.com',
  '/$imagePackRepository/releases/download/$imagePackTag/'
      '${imagePackAssetName(shard)}',
);

String bundledImagesFileName(int version, int shard) =>
    'products_pl_images_v${version}_$shard.db';

typedef AssetLoader = Future<ByteData> Function(String asset);

/// Copies [asset] to the databases folder as [fileName] (only when missing)
/// and opens it read-only.
Future<Database> openAssetDatabase(
  String asset,
  String fileName, {
  DatabaseFactory? factory,
  AssetLoader? loadAsset,
}) async {
  final dbFactory = factory ?? databaseFactory;
  final path = p.join(await dbFactory.getDatabasesPath(), fileName);
  if (!await dbFactory.databaseExists(path)) {
    final data = await (loadAsset ?? rootBundle.load)(asset);
    await dbFactory.writeDatabaseBytes(
      path,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }
  return dbFactory.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
  );
}

/// Opens the bundled product database (copying it on first run or after an
/// update) and deletes files left by older dataset versions and older image
/// packs.
Future<Database> openBundledProductsDb({
  DatabaseFactory? factory,
  AssetLoader? loadAsset,
}) async {
  final dbFactory = factory ?? databaseFactory;
  final db = await openAssetDatabase(
    bundledDbAsset,
    bundledDbFileName(bundledDbVersion),
    factory: dbFactory,
    loadAsset: loadAsset,
  );
  final dir = await dbFactory.getDatabasesPath();
  for (var old = 1; old < bundledDbVersion; old++) {
    await dbFactory.deleteDatabase(p.join(dir, bundledDbFileName(old)));
  }
  for (var old = 1; old < imagePackVersion; old++) {
    for (var shard = 0; shard < _maxOldShards; shard++) {
      await dbFactory.deleteDatabase(
        p.join(dir, bundledImagesFileName(old, shard)),
      );
    }
  }
  return db;
}
