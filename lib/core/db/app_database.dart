import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Schema migrations. Index i holds the statements that upgrade the schema
/// from version i to i + 1. Never edit an existing entry: append a new one.
const List<List<String>> migrations = [
  // v1: product cache + meal diary.
  [
    '''
    CREATE TABLE products (
      barcode TEXT PRIMARY KEY,
      name TEXT,
      brand TEXT,
      ingredients TEXT,
      image_url TEXT,
      kcal REAL,
      protein REAL,
      fat REAL,
      carbs REAL,
      fetched_at INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE diary_entries (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      barcode TEXT,
      product_name TEXT NOT NULL,
      grams REAL NOT NULL,
      meal_type TEXT NOT NULL,
      date TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      kcal_100 REAL,
      protein_100 REAL,
      fat_100 REAL,
      carbs_100 REAL
    )
    ''',
    'CREATE INDEX idx_diary_entries_date ON diary_entries(date)',
  ],
];

int get schemaVersion => migrations.length;

const databaseFileName = 'kesik.db';

/// Opens (and creates / migrates) the app database.
///
/// [factory] and [path] are injectable for tests (sqflite_common_ffi,
/// `inMemoryDatabasePath`).
Future<Database> openAppDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final dbFactory = factory ?? databaseFactory;
  final dbPath = path ?? await _defaultPath(dbFactory);
  return dbFactory.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      onCreate: (db, version) => _migrate(db, 0, version),
      onUpgrade: _migrate,
    ),
  );
}

Future<String> _defaultPath(DatabaseFactory factory) async {
  final dir = await factory.getDatabasesPath();
  return p.join(dir, databaseFileName);
}

Future<void> _migrate(Database db, int from, int to) async {
  final batch = db.batch();
  for (var v = from; v < to; v++) {
    for (final statement in migrations[v]) {
      batch.execute(statement);
    }
  }
  await batch.commit(noResult: true);
}
