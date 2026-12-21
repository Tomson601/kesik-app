import 'package:sqflite/sqflite.dart';

import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../diary/domain/diary_entry.dart';
import '../../diary/domain/meal_type.dart';
import '../../stores/domain/store.dart';

/// Planned meals in the `meal_plan` table. A planned item has the same shape
/// as a diary entry, so [DiaryEntry] is reused (its `date` is the planned
/// day).
class MealPlanRepository {
  MealPlanRepository(this._db);

  final Database _db;

  static const _table = 'meal_plan';

  Future<DiaryEntry> add(DiaryEntry item) async {
    final id = await _db.insert(_table, itemToRow(item)..remove('id'));
    return item.copyWith(id: id);
  }

  Future<void> addAll(List<DiaryEntry> items) async {
    final batch = _db.batch();
    for (final item in items) {
      batch.insert(_table, itemToRow(item)..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  Future<void> update(DiaryEntry item) => _db.update(
    _table,
    itemToRow(item)..remove('id'),
    where: 'id = ?',
    whereArgs: [item.id],
  );

  Future<void> delete(int id) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [id]);

  Future<void> deleteDate(String date) =>
      _db.delete(_table, where: 'date = ?', whereArgs: [date]);

  /// Items from [from] to [to] (date keys, inclusive), in day order.
  Future<List<DiaryEntry>> itemsBetween(String from, String to) async {
    final rows = await _db.query(
      _table,
      where: 'date BETWEEN ? AND ?',
      whereArgs: [from, to],
      orderBy: 'date ASC, created_at ASC, id ASC',
    );
    return rows.map(itemFromRow).toList();
  }

  static Map<String, Object?> itemToRow(DiaryEntry e) => {
    'id': e.id,
    'barcode': e.barcode,
    'product_name': e.productName,
    'amount': e.amount,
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

  static DiaryEntry itemFromRow(Map<String, Object?> row) => DiaryEntry(
    id: row['id'] as int?,
    barcode: row['barcode'] as String?,
    productName: row['product_name']! as String,
    amount: (row['amount']! as num).toDouble(),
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
