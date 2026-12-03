import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kesik/features/catalog/data/generic_food_catalog.dart';
import 'package:kesik/features/catalog/domain/generic_food.dart';
import 'package:kesik/features/food_recognition/data/image_preprocessing.dart';
import 'package:kesik/features/food_recognition/domain/food_prediction.dart';

void main() {
  group('topPredictions', () {
    const labels = [backgroundLabel, 'Pierogi', 'Sushi', 'Pizza', 'Kalduny'];

    test('sorts by score, skips background and zero scores', () {
      final top = topPredictions([200, 30, 0, 128, 10], labels);
      expect(top, [
        const FoodPrediction('Pizza', 0.5),
        FoodPrediction('Pierogi', 30 / 256),
        FoodPrediction('Kalduny', 10 / 256),
      ]);
    });

    test('limits the count and tolerates fewer scores than labels', () {
      expect(topPredictions([0, 5, 6], labels, count: 1).single.label, 'Sushi');
    });
  });

  group('dishSuggestions', () {
    final catalog = GenericFoodCatalog([
      const GenericFood(
        id: 'pierogi',
        name: 'Pierogi',
        category: FoodCategory.mains,
        labels: ['Pierogi', 'Kalduny'],
      ),
      const GenericFood(
        id: 'pizza',
        name: 'Pizza',
        category: FoodCategory.fastFood,
        labels: ['Pizza'],
      ),
    ]);

    test('adds up classes of the same food and drops unknown ones', () {
      final suggestions = dishSuggestions([
        const FoodPrediction('Sushi', 0.5),
        const FoodPrediction('Pizza', 0.3),
        const FoodPrediction('Pierogi', 0.2),
        const FoodPrediction('Kalduny', 0.15),
      ], catalog);
      expect(suggestions.map((s) => s.food.id), ['pierogi', 'pizza']);
      expect(suggestions.first.confidence, closeTo(0.35, 1e-9));
    });

    test('skips very unlikely foods', () {
      expect(
        dishSuggestions([const FoodPrediction('Pizza', 0.01)], catalog),
        isEmpty,
      );
    });
  });

  group('image preprocessing', () {
    Uint8List png(int width, int height) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(200, 100, 50));
      return img.encodePng(image);
    }

    test('model input is size x size RGB', () {
      final input = preprocessForModel(png(320, 240))!;
      expect(input, hasLength(192 * 192 * 3));
      expect(input.sublist(0, 3), [200, 100, 50]);
    });

    test('undecodable bytes give null', () {
      expect(preprocessForModel(Uint8List.fromList([1, 2, 3])), isNull);
      expect(shrinkPhoto(Uint8List.fromList([1, 2, 3])), isNull);
    });

    test('photos are shrunk to the max side as JPEG', () {
      final small = img.decodeJpg(shrinkPhoto(png(400, 1000), maxSide: 500)!)!;
      expect(small.height, 500);
      expect(small.width, 200);
      final kept = img.decodeJpg(shrinkPhoto(png(300, 200), maxSide: 500)!)!;
      expect(kept.width, 300);
    });
  });
}
