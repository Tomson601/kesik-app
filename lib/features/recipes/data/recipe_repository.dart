import 'package:sqflite/sqflite.dart';

import '../../../core/models/nutriments.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../product/data/product_local_source.dart';
import '../domain/recipe.dart';

/// Recipes in `recipes` + `recipe_items`, mirrored as a product row
/// (values per 100 g) so search and the diary treat them like products.
class RecipeRepository {
  RecipeRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Database _db;
  final DateTime Function() _clock;

  Future<List<Recipe>> all() async {
    final rows = await _db.query('recipes', orderBy: 'name COLLATE NOCASE');
    final items = await _db.query('recipe_items', orderBy: 'position');
    final byRecipe = <String, List<RecipeItem>>{};
    for (final row in items) {
      (byRecipe[row['recipe_id']! as String] ??= []).add(_itemFromRow(row));
    }
    return [
      for (final row in rows) _fromRow(row, byRecipe[row['id']] ?? const []),
    ];
  }

  Future<Recipe?> find(String id) async {
    final rows = await _db.query(
      'recipes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final items = await _db.query(
      'recipe_items',
      where: 'recipe_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    return _fromRow(rows.single, items.map(_itemFromRow).toList());
  }

  /// Creates or replaces [recipe] and its product row.
  Future<void> save(Recipe recipe) async {
    final now = _clock().millisecondsSinceEpoch;
    await _db.transaction((txn) async {
      await txn.insert('recipes', {
        'id': recipe.id,
        'name': recipe.name,
        'cooked_weight': recipe.cookedWeight,
        'servings': recipe.servings,
        'photo_path': recipe.photoPath,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.delete(
        'recipe_items',
        where: 'recipe_id = ?',
        whereArgs: [recipe.id],
      );
      for (var i = 0; i < recipe.items.length; i++) {
        await txn.insert(
          'recipe_items',
          _itemToRow(recipe.id, i, recipe.items[i]),
        );
      }
      await txn.insert('products', {
        ...SqfliteProductLocalSource.productToRow(recipe.toProduct()),
        'fetched_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Deletes the recipe; diary entries keep their own copy of values.
  Future<void> delete(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('recipe_items', where: 'recipe_id = ?', whereArgs: [id]);
      await txn.delete('recipes', where: 'id = ?', whereArgs: [id]);
      await txn.delete('products', where: 'barcode = ?', whereArgs: [id]);
    });
  }

  static Recipe _fromRow(Map<String, Object?> row, List<RecipeItem> items) =>
      Recipe(
        id: row['id']! as String,
        name: row['name']! as String,
        items: items,
        cookedWeight: (row['cooked_weight'] as num?)?.toDouble(),
        servings: (row['servings'] as num?)?.toDouble(),
        photoPath: row['photo_path'] as String?,
      );

  static Map<String, Object?> _itemToRow(
    String recipeId,
    int position,
    RecipeItem item,
  ) => {
    'recipe_id': recipeId,
    'position': position,
    'barcode': item.barcode,
    'product_name': item.name,
    'amount': item.amount,
    'unit': item.unit.symbol,
    'kcal_100': item.per100.kcal,
    'protein_100': item.per100.protein,
    'fat_100': item.per100.fat,
    'carbs_100': item.per100.carbs,
  };

  static RecipeItem _itemFromRow(Map<String, Object?> row) => RecipeItem(
    barcode: row['barcode'] as String?,
    name: row['product_name']! as String,
    amount: (row['amount']! as num).toDouble(),
    unit: NutritionUnit.fromSymbol(row['unit'] as String?),
    per100: Nutriments(
      kcal: (row['kcal_100'] as num?)?.toDouble(),
      protein: (row['protein_100'] as num?)?.toDouble(),
      fat: (row['fat_100'] as num?)?.toDouble(),
      carbs: (row['carbs_100'] as num?)?.toDouble(),
    ),
  );
}
