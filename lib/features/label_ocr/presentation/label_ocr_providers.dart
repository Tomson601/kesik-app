import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/label_text_recognizer.dart';

final labelTextRecognizerProvider = Provider<LabelTextRecognizer>(
  (ref) => MlKitLabelTextRecognizer(),
);

final labelImagePickerProvider = Provider<LabelImagePicker>(
  (ref) => SystemLabelImagePicker(),
);
