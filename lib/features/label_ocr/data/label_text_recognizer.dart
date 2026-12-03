import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/nutrition_label_parser.dart';

/// Recognizes text lines (with positions) on a photo.
abstract interface class LabelTextRecognizer {
  Future<List<OcrLine>> recognize(String imagePath);
}

/// On-device ML Kit text recognition (Latin script, works offline).
class MlKitLabelTextRecognizer implements LabelTextRecognizer {
  @override
  Future<List<OcrLine>> recognize(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      return [
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              line.text,
              left: line.boundingBox.left,
              top: line.boundingBox.top,
              width: line.boundingBox.width,
              height: line.boundingBox.height,
            ),
      ];
    } finally {
      await recognizer.close();
    }
  }
}

enum LabelImageSource { camera, gallery }

/// Thrown when the user refused camera access.
class CameraAccessDenied implements Exception {
  const CameraAccessDenied();
}

/// Picks a photo of a label; null when the user cancelled.
abstract interface class LabelImagePicker {
  Future<String?> pick(LabelImageSource source);
}

/// image_picker: the system camera / gallery. On Android the camera
/// permission is requested only now, when the user wants a photo.
class SystemLabelImagePicker implements LabelImagePicker {
  final _picker = ImagePicker();

  @override
  Future<String?> pick(LabelImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == LabelImageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        // Enough for small label text, keeps recognition fast.
        maxWidth: 2000,
        maxHeight: 2000,
      );
      return file?.path;
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') throw const CameraAccessDenied();
      rethrow;
    }
  }
}
