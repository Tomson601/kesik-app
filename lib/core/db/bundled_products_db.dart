import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Version of assets/db/products_pl.db. Bump together with DATASET_VERSION
/// in tool/product_db/build_product_db.py so the new file gets copied.
const bundledDbVersion = 1;
const bundledDbAsset = 'assets/db/products_pl.db';

String bundledDbFileName(int version) => 'products_pl_v$version.db';

/// Copies the bundled product database out of the app assets (first run or
/// after an update) and opens it read-only.
Future<Database> openBundledProductsDb({
  DatabaseFactory? factory,
  Future<ByteData> Function(String asset)? loadAsset,
}) async {
  final dbFactory = factory ?? databaseFactory;
  final dir = await dbFactory.getDatabasesPath();
  final path = p.join(dir, bundledDbFileName(bundledDbVersion));

  if (!await dbFactory.databaseExists(path)) {
    final data = await (loadAsset ?? rootBundle.load)(bundledDbAsset);
    await dbFactory.writeDatabaseBytes(
      path,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    for (var old = 1; old < bundledDbVersion; old++) {
      await dbFactory.deleteDatabase(p.join(dir, bundledDbFileName(old)));
    }
  }
  return dbFactory.openDatabase(
    path,
    options: OpenDatabaseOptions(readOnly: true),
  );
}
