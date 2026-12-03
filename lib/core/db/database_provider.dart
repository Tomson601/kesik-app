import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

/// The app-wide database, opened once. Override in tests.
final databaseProvider = FutureProvider<Database>((ref) => openAppDatabase());
