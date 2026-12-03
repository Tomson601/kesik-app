import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/widgets/pick_photo.dart';
import '../domain/nutrition_label_parser.dart';
import 'label_ocr_providers.dart';

/// Lets the user photograph a nutrition table and reads its values.
/// Returns null when cancelled or nothing could be read (the user is told
/// why with a snack bar).
Future<LabelNutrition?> scanNutritionLabel(
  BuildContext context,
  WidgetRef ref,
) async {
  final path = await pickPhoto(context, ref, hint: S.scanLabelHint);
  if (path == null || !context.mounted) return null;

  final messenger = ScaffoldMessenger.of(context);
  void tell(String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));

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
