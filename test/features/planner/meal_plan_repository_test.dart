import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/core/models/product.dart';
import 'package:kesik/core/photos/photo_store.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/planner/data/meal_plan_repository.dart';
import 'package:kesik/features/product/data/product_local_source.dart';
import 'package:kesik/features/recipes/data/recipe_repository.dart';
import 'package:kesik/features/recipes/domain/recipe.dart';

import '../../helpers/test_database.dart';

DiaryEntry _item(String date, MealType meal, {String name = 'Pierogi'}) =>
    DiaryEntry(
      barcode: 'g:pierogi',
      productName: name,
      amount: 250,
      mealType: meal,
      date: date,
      createdAt: DateTime(2026, 12, 3, 10),
      per100: const Nutriments(kcal: 195, protein: 5.3, carbs: 29.6),
    );

void main() {
  group('MealPlanRepository', () {
    test('adds, lists by date range, updates and deletes', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final repo = MealPlanRepository(db);

      final saved = await repo.add(_item('2026-12-04', MealType.lunch));
      expect(saved.id, isNotNull);
      await repo.addAll([
        _item('2026-12-05', MealType.breakfast, name: 'Owsianka'),
        _item('2026-12-09', MealType.dinner),
      ]);

      final items = await repo.itemsBetween('2026-12-04', '2026-12-05');
      expect(items.map((i) => i.productName), ['Pierogi', 'Owsianka']);
      // Unknown values stay unknown (fat was not given).
      expect(items.first.per100.fat, isNull);
      expect(items.first.per100.kcal, 195);
      expect(items.first.barcode, 'g:pierogi');

      await repo.update(saved.copyWith(amount: 300));
      expect(
        (await repo.itemsBetween('2026-12-04', '2026-12-04')).single.amount,
        300,
      );

      await repo.delete(saved.id!);
      await repo.deleteDate('2026-12-05');
      final left = await repo.itemsBetween('2026-12-01', '2026-12-31');
      expect(left.single.date, '2026-12-09');
    });
  });

  group('photos of own products and dishes', () {
    test('product photo path is stored and can be cleared', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final source = SqfliteProductLocalSource(db);
      const product = Product(
        barcode: 'user:1',
        name: 'Ciasto babci',
        photoPath: '/data/photos/photo_1.jpg',
      );
      await source.save(product);
      expect((await source.find('user:1'))!.photoPath, product.photoPath);
      expect(product.copyWith(clearPhoto: true).photoPath, isNull);
      expect(Product.fromJson(product.toJson()), product);
    });

    test('recipe photo path is stored', () async {
      final db = await openTestDatabase();
      addTearDown(db.close);
      final repo = RecipeRepository(db);
      const recipe = Recipe(
        id: 'r1',
        name: 'Leczo',
        photoPath: '/data/photos/photo_2.jpg',
      );
      await repo.save(recipe);
      expect((await repo.find('r1'))!.photoPath, recipe.photoPath);
      expect(Recipe.fromJson(recipe.toJson()), recipe);
      expect(recipe.copyWith(clearPhoto: true).photoPath, isNull);
    });

    test('PhotoStore saves a shrunk JPEG copy and deletes it', () async {
      final dir = await Directory.systemTemp.createTemp('kesik_photos');
      addTearDown(() => dir.delete(recursive: true));
      final source = File('${dir.path}/source.png')
        ..writeAsBytesSync(img.encodePng(img.Image(width: 2000, height: 1000)));
      final store = PhotoStore(
        baseDir: () async => dir,
        clock: () => DateTime.fromMicrosecondsSinceEpoch(42),
      );

      final path = (await store.save(source.path))!;
      expect(path, endsWith('photo_42.jpg'));
      final saved = img.decodeJpg(File(path).readAsBytesSync())!;
      expect(saved.width, 1024);

      await store.delete(path);
      expect(File(path).existsSync(), isFalse);
      // Missing files and null are ignored.
      await store.delete(path);
      await store.delete(null);
    });

    test('PhotoStore ignores files that are not images', () async {
      final dir = await Directory.systemTemp.createTemp('kesik_photos');
      addTearDown(() => dir.delete(recursive: true));
      final source = File('${dir.path}/notes.txt')..writeAsStringSync('hi');
      final store = PhotoStore(baseDir: () async => dir);
      expect(await store.save(source.path), isNull);
    });
  });
}
