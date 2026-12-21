import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/label_ocr/data/label_text_recognizer.dart';
import '../../features/label_ocr/presentation/label_ocr_providers.dart';
import '../strings.dart';

/// Asks camera or gallery (with [hint] on top) and returns the photo path,
/// or null when cancelled. Refused camera access and errors are explained
/// with a snack bar.
Future<String?> pickPhoto(
  BuildContext context,
  WidgetRef ref, {
  required String hint,
}) async {
  final source = await showModalBottomSheet<LabelImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(hint, textAlign: TextAlign.center),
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
  try {
    return await ref.read(labelImagePickerProvider).pick(source);
  } on CameraAccessDenied {
    messenger.showSnackBar(const SnackBar(content: Text(S.cameraDenied)));
  } catch (e) {
    debugPrint('Image pick failed: $e');
    messenger.showSnackBar(const SnackBar(content: Text(S.photoError)));
  }
  return null;
}
