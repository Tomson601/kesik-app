import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../photos/photo_store.dart';
import '../strings.dart';
import 'pick_photo.dart';

/// Photo of a user product or dish in a form: add, replace or remove.
/// Reports the new stored path (null when removed) via [onChanged].
class PhotoField extends ConsumerStatefulWidget {
  const PhotoField({super.key, required this.path, required this.onChanged});

  final String? path;
  final ValueChanged<String?> onChanged;

  @override
  ConsumerState<PhotoField> createState() => _PhotoFieldState();
}

class _PhotoFieldState extends ConsumerState<PhotoField> {
  bool _busy = false;

  Future<void> _pick() async {
    final source = await pickPhoto(context, ref, hint: S.photoHint);
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final stored = await ref.read(photoStoreProvider).save(source);
      if (stored != null) {
        widget.onChanged(stored);
      } else if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.photoError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final path = widget.path;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 88,
            height: 88,
            color: theme.colorScheme.surfaceContainerHighest,
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : path == null
                ? Icon(
                    Icons.add_a_photo_outlined,
                    color: theme.colorScheme.onSurfaceVariant,
                  )
                : Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined),
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.photo, style: theme.textTheme.titleSmall),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _busy ? null : _pick,
                    child: Text(path == null ? S.addPhoto : S.changePhoto),
                  ),
                  if (path != null)
                    TextButton(
                      onPressed: _busy ? null : () => widget.onChanged(null),
                      child: const Text(S.removePhoto),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
