import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../data/label_text_recognizer.dart';
import '../domain/nutrition_label_parser.dart';
import 'label_ocr_providers.dart';

/// Lets the user photograph a nutrition table and reads its values.
/// Returns null when cancelled or nothing could be read (the user is told
/// why with a snack bar).
Future<LabelNutrition?> scanNutritionLabel(
  BuildContext context,
  WidgetRef ref,
) async {
  final source = await showModalBottomSheet<LabelImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(S.scanLabelHint, textAlign: TextAlign.center),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text(S.takePhoto),
            onTap: () => Navigator.of(context).pop(LabelImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text(S.chooseFromGallery),
            onTap: () => Navigator.of(context).pop(LabelImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return null;

  final messenger = ScaffoldMessenger.of(context);
  void tell(String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));

  final String? path;
  try {
    path = await ref.read(labelImagePickerProvider).pick(source);
  } on CameraAccessDenied {
    tell(S.labelCameraDenied);
    return null;
  } catch (e) {
    debugPrint('Image pick failed: $e');
    tell(S.labelError);
    return null;
  }
  if (path == null || !context.mounted) return null;

  final navigator = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text(S.recognizing)),
          ],
        ),
      ),
    ),
  );
  LabelNutrition? result;
  try {
    final lines = await ref.read(labelTextRecognizerProvider).recognize(path);
    result = parseNutritionLabel(lines);
  } catch (e) {
    debugPrint('Text recognition failed: $e');
  } finally {
    navigator.pop();
  }

  if (result == null) {
    tell(S.labelError);
    return null;
  }
  if (result.isEmpty) {
    tell(S.labelNothingFound);
    return null;
  }
  tell(S.labelFilled(result.foundCount));
  return result;
}
