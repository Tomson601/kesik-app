import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../catalog/presentation/catalog_providers.dart';
import '../data/food_classifier.dart';
import '../domain/food_prediction.dart';

/// The dish recognition model, loaded once and kept.
final foodClassifierProvider = FutureProvider<FoodClassifier>((ref) async {
  final classifier = await TfliteFoodClassifier.load();
  ref.onDispose(classifier.close);
  return classifier;
});

/// Result of recognizing one photo.
class RecognitionResult {
  const RecognitionResult({
    required this.suggestions,
    required this.predictions,
  });

  /// Catalog foods to choose from, most probable first.
  final List<DishSuggestion> suggestions;

  /// Raw model classes (shown when nothing maps to the catalog).
  final List<FoodPrediction> predictions;
}

final recognitionProvider = FutureProvider.autoDispose
    .family<RecognitionResult, String>((ref, imagePath) async {
      final classifier = await ref.watch(foodClassifierProvider.future);
      final catalog = await ref.watch(genericFoodCatalogProvider.future);
      final predictions = await classifier.classify(
        await File(imagePath).readAsBytes(),
      );
      return RecognitionResult(
        suggestions: dishSuggestions(predictions, catalog),
        predictions: predictions,
      );
    });
