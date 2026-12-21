import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../domain/food_prediction.dart';
import 'image_preprocessing.dart';

/// Recognizes dishes in a photo. Behind an interface so the model can be
/// swapped (or faked in tests).
abstract interface class FoodClassifier {
  /// Most probable classes for the photo [imageBytes]; empty when the image
  /// cannot be read.
  Future<List<FoodPrediction>> classify(Uint8List imageBytes);

  void close();
}

/// Google AIY Vision food classifier V1 (MobileNet V1, 2024 classes,
/// 192×192 uint8 RGB input, uint8 softmax output with scale 1/256).
class TfliteFoodClassifier implements FoodClassifier {
  TfliteFoodClassifier._(this._interpreter, this._labels);

  static const modelAsset = 'assets/models/food_v1.tflite';
  static const labelsAsset = 'assets/models/food_v1_labels.txt';
  static const inputSize = 192;

  final Interpreter _interpreter;
  final List<String> _labels;

  static Future<TfliteFoodClassifier> load() async {
    final labels = (await rootBundle.loadString(labelsAsset))
        .split('\n')
        .where((l) => l.isNotEmpty)
        .toList();
    final interpreter = await Interpreter.fromAsset(
      modelAsset,
      options: InterpreterOptions()..threads = 2,
    );
    return TfliteFoodClassifier._(interpreter, labels);
  }

  @override
  Future<List<FoodPrediction>> classify(Uint8List imageBytes) async {
    // Decoding a camera photo takes a while: do it off the UI thread.
    final input = await compute(preprocessForModel, imageBytes);
    if (input == null) return const [];
    final output = Uint8List(_labels.length);
    _interpreter.run(input, output);
    return topPredictions(output, _labels);
  }

  @override
  void close() => _interpreter.close();
}
