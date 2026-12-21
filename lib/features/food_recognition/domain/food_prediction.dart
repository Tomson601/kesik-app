import '../../catalog/data/generic_food_catalog.dart';
import '../../catalog/domain/generic_food.dart';

/// One class of the recognition model with its probability (0..1).
class FoodPrediction {
  const FoodPrediction(this.label, this.confidence);

  final String label;
  final double confidence;

  @override
  bool operator ==(Object other) =>
      other is FoodPrediction &&
      other.label == label &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(label, confidence);

  @override
  String toString() => 'FoodPrediction($label, $confidence)';
}

/// The model's "not food" class.
const backgroundLabel = '__background__';

/// The [count] most probable classes from quantized [scores] (uint8, the
/// probability is `score * scale`), without the background class.
List<FoodPrediction> topPredictions(
  List<int> scores,
  List<String> labels, {
  double scale = 1 / 256,
  int count = 10,
}) {
  final order = [
    for (var i = 0; i < scores.length && i < labels.length; i++)
      if (labels[i] != backgroundLabel && scores[i] > 0) i,
  ]..sort((a, b) => scores[b].compareTo(scores[a]));
  return [
    for (final i in order.take(count))
      FoodPrediction(labels[i], scores[i] * scale),
  ];
}

/// A catalog food suggested for a photo.
class DishSuggestion {
  const DishSuggestion(this.food, this.confidence);

  final GenericFood food;

  /// Sum of the probabilities of the model classes meaning [food].
  final double confidence;

  @override
  String toString() => 'DishSuggestion(${food.id}, $confidence)';
}

/// Catalog foods for [predictions], most probable first. Classes meaning the
/// same food are added up; classes without a catalog food are skipped.
List<DishSuggestion> dishSuggestions(
  List<FoodPrediction> predictions,
  GenericFoodCatalog catalog, {
  int count = 3,
  double minConfidence = 0.03,
}) {
  final byFood = <GenericFood, double>{};
  for (final p in predictions) {
    final food = catalog.byLabel(p.label);
    if (food != null) byFood[food] = (byFood[food] ?? 0) + p.confidence;
  }
  final suggestions = [
    for (final e in byFood.entries)
      if (e.value >= minConfidence) DishSuggestion(e.key, e.value),
  ]..sort((a, b) => b.confidence.compareTo(a.confidence));
  return suggestions.take(count).toList();
}
