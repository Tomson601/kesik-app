import 'package:kesik/features/search/domain/search_text.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Same schema as tool/product_db/build_product_db.py.
const bundledSchema = [
  'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
  '''
CREATE TABLE products (
  barcode TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  brand TEXT,
  search_text TEXT NOT NULL,
  search_lemmas TEXT NOT NULL,
  kcal REAL,
  protein REAL,
  fat REAL,
  carbs REAL,
  unit TEXT NOT NULL,
  package_quantity REAL,
  serving_quantity REAL,
  ingredients TEXT,
  image_url TEXT,
  popularity INTEGER NOT NULL,
  stores TEXT
)
''',
  'CREATE TABLE word_forms (form TEXT PRIMARY KEY, lemmas TEXT NOT NULL)',
];

Future<void> createBundledSchema(Database db) async {
  for (final statement in bundledSchema) {
    await db.execute(statement);
  }
}

/// In-memory bundled DB. Each product may give `lemmas` (space separated
/// base forms); by default the normalized words are used.
Future<Database> openTestBundledDb(
  List<Map<String, Object?>> products, {
  Map<String, String> wordForms = const {},
  Map<String, String> meta = const {},
}) async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      // Separate from the in-memory cache DB opened by openTestDatabase().
      singleInstance: false,
      onCreate: (db, _) => createBundledSchema(db),
    ),
  );
  for (final p in products) {
    final row = {...p};
    final lemmas = row.remove('lemmas') as String?;
    final searchText = normalizeForSearch('${p['name']} ${p['brand'] ?? ''}');
    await db.insert('products', {
      'unit': 'g',
      'popularity': 0,
      ...row,
      'search_text': searchText,
      'search_lemmas': ' ${lemmas ?? searchText} ',
    });
  }
  for (final e in wordForms.entries) {
    await db.insert('word_forms', {'form': e.key, 'lemmas': e.value});
  }
  for (final e in meta.entries) {
    await db.insert('meta', {'key': e.key, 'value': e.value});
  }
  return db;
}
