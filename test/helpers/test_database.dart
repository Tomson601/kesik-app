import 'package:kesik/core/db/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens a fresh in-memory app database using the FFI implementation.
Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return openAppDatabase(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
  );
}
