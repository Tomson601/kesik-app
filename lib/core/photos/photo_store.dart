import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/food_recognition/data/image_preprocessing.dart';

/// Stores the user's photos of products and dishes in app storage (not in
/// the gallery), shrunk to JPEG.
class PhotoStore {
  PhotoStore({
    Future<Directory> Function()? baseDir,
    DateTime Function()? clock,
  }) : _baseDir = baseDir ?? getApplicationDocumentsDirectory,
       _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _baseDir;
  final DateTime Function() _clock;

  Future<Directory> _dir() async {
    final dir = Directory(p.join((await _baseDir()).path, 'photos'));
    await dir.create(recursive: true);
    return dir;
  }

  /// Copies the photo at [sourcePath] into app storage; returns the new
  /// path, or null when it is not an image.
  Future<String?> save(String sourcePath) async {
    final bytes = await File(sourcePath).readAsBytes();
    final jpeg = await compute(shrinkPhoto, bytes);
    if (jpeg == null) return null;
    final file = File(
      p.join(
        (await _dir()).path,
        'photo_${_clock().microsecondsSinceEpoch}.jpg',
      ),
    );
    await file.writeAsBytes(jpeg, flush: true);
    return file.path;
  }

  /// Deletes a stored photo; missing files are ignored.
  Future<void> delete(String? path) async {
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('Photo not deleted: $e');
    }
  }
}

final photoStoreProvider = Provider<PhotoStore>((ref) => PhotoStore());
