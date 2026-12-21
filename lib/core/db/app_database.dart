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
  // v2: measurement unit (g / ml) and package / serving sizes.
  [
    "ALTER TABLE products ADD COLUMN unit TEXT NOT NULL DEFAULT 'g'",
    'ALTER TABLE products ADD COLUMN package_quantity REAL',
    'ALTER TABLE products ADD COLUMN serving_quantity REAL',
    "ALTER TABLE diary_entries ADD COLUMN unit TEXT NOT NULL DEFAULT 'g'",
    // The product table is only a cache; drop v1 rows so they are fetched
    // again with unit and package data.
    'DELETE FROM products',
  ],
  // v3: single-row user profile with daily goals.
  [
    '''
    CREATE TABLE user_profile (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      goal TEXT NOT NULL,
      pace TEXT NOT NULL,
      sex TEXT NOT NULL,
      birth_year INTEGER,
      height_cm REAL,
      weight_kg REAL,
      activity TEXT NOT NULL,
      kcal_goal REAL,
      protein_goal REAL,
      fat_goal REAL,
      carbs_goal REAL,
      updated_at INTEGER NOT NULL
    )
    ''',
  ],
  // v4: user products (own entries and corrections of API data).
  [
    "ALTER TABLE products ADD COLUMN source TEXT NOT NULL DEFAULT 'off'",
    'CREATE INDEX idx_products_source ON products(source)',
  ],
  // v5: user recipes. Each recipe also has a row in products
  // (source = 'recipe') with values per 100 g, used by search and diary.
  [
    '''
    CREATE TABLE recipes (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      cooked_weight REAL,
      servings REAL,
      updated_at INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE recipe_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      recipe_id TEXT NOT NULL,
      position INTEGER NOT NULL,
      barcode TEXT,
      product_name TEXT NOT NULL,
      amount REAL NOT NULL,
      unit TEXT NOT NULL DEFAULT 'g',
      kcal_100 REAL,
      protein_100 REAL,
      fat_100 REAL,
      carbs_100 REAL
    )
    ''',
    'CREATE INDEX idx_recipe_items_recipe ON recipe_items(recipe_id)',
  ],
  // v6: app preferences (key-value).
  ['CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT)'],
  // v7: body weight history, one measurement per day.
  [
    '''
    CREATE TABLE weight_log (
      date TEXT PRIMARY KEY,
      weight_kg REAL NOT NULL,
      created_at INTEGER NOT NULL
    )
    ''',
  ],
  // v8: meal plan, same shape as the diary (per-100 values copied in).
  [
    '''
    CREATE TABLE meal_plan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      barcode TEXT,
      product_name TEXT NOT NULL,
      amount REAL NOT NULL,
      unit TEXT NOT NULL DEFAULT 'g',
      meal_type TEXT NOT NULL,
      date TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      kcal_100 REAL,
      protein_100 REAL,
      fat_100 REAL,
      carbs_100 REAL
    )
    ''',
    'CREATE INDEX idx_meal_plan_date ON meal_plan(date)',
  ],
  // v9: photos of user products and recipes (file path in app storage).
  [
    'ALTER TABLE products ADD COLUMN photo_path TEXT',
    'ALTER TABLE recipes ADD COLUMN photo_path TEXT',
  ],
  // v10: calendar events, water and supplement log, weekly workout plan.
  [
    '''
    CREATE TABLE calendar_events (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      notes TEXT,
      date TEXT NOT NULL,
      start_minute INTEGER,
      end_minute INTEGER,
      color INTEGER NOT NULL DEFAULT 0,
      repeat TEXT NOT NULL DEFAULT 'none',
      remind_before INTEGER,
      created_at INTEGER NOT NULL
    )
    ''',
    'CREATE INDEX idx_calendar_events_date ON calendar_events(date)',
    '''
    CREATE TABLE water_log (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      date TEXT NOT NULL,
      ml INTEGER NOT NULL,
      created_at INTEGER NOT NULL
    )
    ''',
    'CREATE INDEX idx_water_log_date ON water_log(date)',
    '''
    CREATE TABLE supplement_log (
      date TEXT NOT NULL,
      supplement TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      PRIMARY KEY (date, supplement)
    )
    ''',
    '''
    CREATE TABLE workout_days (
      weekday INTEGER PRIMARY KEY,
      name TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE workout_exercises (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      weekday INTEGER NOT NULL,
      position INTEGER NOT NULL,
      name TEXT NOT NULL,
      sets INTEGER,
      reps TEXT,
      weight_kg REAL
    )
    ''',
    'CREATE INDEX idx_workout_exercises_day ON workout_exercises(weekday)',
    '''
    CREATE TABLE workout_checks (
      date TEXT NOT NULL,
      exercise_id INTEGER NOT NULL,
      PRIMARY KEY (date, exercise_id)
    )
    ''',
  ],
  // v11: rotating workout weeks (A / B / C). The existing plan becomes
  // week A (0). workout_days gets a new primary key, so it is rebuilt.
  [
    '''
    CREATE TABLE workout_days_v11 (
      week INTEGER NOT NULL DEFAULT 0,
      weekday INTEGER NOT NULL,
      name TEXT NOT NULL,
      PRIMARY KEY (week, weekday)
    )
    ''',
    'INSERT INTO workout_days_v11 (week, weekday, name) '
        'SELECT 0, weekday, name FROM workout_days',
    'DROP TABLE workout_days',
    'ALTER TABLE workout_days_v11 RENAME TO workout_days',
    'ALTER TABLE workout_exercises ADD COLUMN week INTEGER NOT NULL DEFAULT 0',
    'DROP INDEX idx_workout_exercises_day',
    'CREATE INDEX idx_workout_exercises_day '
        'ON workout_exercises(week, weekday)',
    '''
    CREATE TABLE workout_cycle (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      length INTEGER NOT NULL,
      anchor TEXT
    )
    ''',
  ],
  // v12: store badges (comma separated store ids) of products, diary
  // entries and planned meals.
  [
    'ALTER TABLE products ADD COLUMN stores TEXT',
    'ALTER TABLE diary_entries ADD COLUMN stores TEXT',
    'ALTER TABLE meal_plan ADD COLUMN stores TEXT',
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
