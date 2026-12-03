import 'package:kesik/features/search/domain/search_text.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Same schema as tool/product_db/build_product_db.py.
const bundledSchema = '''
CREATE TABLE products (
  barcode TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  brand TEXT,
  search_text TEXT NOT NULL,
  kcal REAL,
  protein REAL,
  fat REAL,
  carbs REAL,
  unit TEXT NOT NULL,
  package_quantity REAL,
  serving_quantity REAL,
  popularity INTEGER NOT NULL
)
''';

Future<Database> openTestBundledDb(List<Map<String, Object?>> products) async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      // Separate from the in-memory cache DB opened by openTestDatabase().
      singleInstance: false,
      onCreate: (db, _) => db.execute(bundledSchema),
    ),
  );
  for (final p in products) {
    await db.insert('products', {
      'unit': 'g',
      'popularity': 0,
      ...p,
      'search_text': normalizeForSearch('${p['name']} ${p['brand'] ?? ''}'),
    });
  }
  return db;
}
