import 'package:sqflite/sqflite.dart';

import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../domain/diary_entry.dart';
import '../domain/meal_type.dart';
import '../../stores/domain/store.dart';

class DiaryRepository {
  DiaryRepository(this._db);

  final Database _db;

  static const _table = 'diary_entries';

  /// Inserts [entry] and returns it with the generated id.
  Future<DiaryEntry> add(DiaryEntry entry) async {
    final row = entryToRow(entry)..remove('id');
    final id = await _db.insert(_table, row);
    return entry.copyWith(id: id);
  }

  Future<void> delete(int id) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [id]);

  Future<List<DiaryEntry>> entriesForDate(String date) async {
    final rows = await _db.query(
      _table,
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(entryFromRow).toList();
  }

  /// Entries from [from] to [to] (date keys, inclusive), oldest first.
  Future<List<DiaryEntry>> entriesBetween(String from, String to) async {
    final rows = await _db.query(
      _table,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [from, to],
      orderBy: 'date ASC, created_at ASC, id ASC',
    );
    return rows.map(entryFromRow).toList();
  }

  /// Every day with at least one entry, newest first.
  Future<List<String>> loggedDates() async {
    final rows = await _db.rawQuery(
      'SELECT DISTINCT date FROM $_table ORDER BY date DESC',
    );
    return [for (final row in rows) row['date']! as String];
  }

  static Map<String, Object?> entryToRow(DiaryEntry e) => {
    'id': e.id,
    'barcode': e.barcode,
    'product_name': e.productName,
    // Column is named `grams` since v1; it holds the amount in `unit`.
    'grams': e.amount,
    'unit': e.unit.symbol,
    'meal_type': e.mealType.dbValue,
    'date': e.date,
    'created_at': e.createdAt.millisecondsSinceEpoch,
    'kcal_100': e.per100.kcal,
    'protein_100': e.per100.protein,
    'fat_100': e.per100.fat,
    'carbs_100': e.per100.carbs,
    'stores': joinStoreIds(e.stores),
  };

  static DiaryEntry entryFromRow(Map<String, Object?> row) => DiaryEntry(
    id: row['id'] as int?,
    barcode: row['barcode'] as String?,
    productName: row['product_name']! as String,
    amount: (row['grams']! as num).toDouble(),
    unit: NutritionUnit.fromSymbol(row['unit'] as String?),
    mealType: MealType.fromDbValue(row['meal_type']! as String),
    date: row['date']! as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    per100: Nutriments(
      kcal: (row['kcal_100'] as num?)?.toDouble(),
      protein: (row['protein_100'] as num?)?.toDouble(),
      fat: (row['fat_100'] as num?)?.toDouble(),
      carbs: (row['carbs_100'] as num?)?.toDouble(),
    ),
    stores: parseStoreIds(row['stores']),
  );
}
