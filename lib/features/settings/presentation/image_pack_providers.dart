import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/network/network_exceptions.dart';
import '../../../core/network/network_providers.dart';
import '../../search/presentation/search_providers.dart';
import '../data/image_pack_downloader.dart';

enum ImagePackStatus {
  /// The dataset has no image pack (or storage is unavailable).
  unavailable,
  missing,
  downloading,
  ready,
}

/// Why the last download failed.
enum ImagePackError { noConnection, failed }

/// State of the optional offline product image pack.
@immutable
class ImagePackState {
  const ImagePackState(
    this.status, {
    this.progress = 0,
    this.sizeBytes = 0,
    this.error,
  });

  final ImagePackStatus status;

  /// 0..1 while [ImagePackStatus.downloading].
  final double progress;

  /// Bytes on disk when [ImagePackStatus.ready].
  final int sizeBytes;

  /// Set after a failed download (status is then [ImagePackStatus.missing]).
  final ImagePackError? error;

  @override
  bool operator ==(Object other) =>
      other is ImagePackState &&
      other.status == status &&
      other.progress == progress &&
      other.sizeBytes == sizeBytes &&
      other.error == error;

  @override
  int get hashCode => Object.hash(status, progress, sizeBytes, error);
}

final imagePackDownloaderProvider = FutureProvider<ImagePackDownloader?>((
  ref,
) async {
  final shards = await ref.watch(imageShardsProvider.future);
  if (shards <= 0) return null;
  return ImagePackDownloader(
    client: ref.watch(httpClientProvider),
    directory: await databaseFactory.getDatabasesPath(),
    shards: shards,
  );
});

/// Downloads / deletes the image pack. Kept alive, so a download started
/// in the onboarding goes on in the background.
class ImagePackNotifier extends AsyncNotifier<ImagePackState> {
  bool _cancelled = false;

  @override
  Future<ImagePackState> build() async {
    try {
      final downloader = await ref.watch(imagePackDownloaderProvider.future);
      if (downloader == null) {
        return const ImagePackState(ImagePackStatus.unavailable);
      }
      return await _stateOnDisk(downloader);
    } catch (e) {
      debugPrint('Image pack unavailable: $e');
      return const ImagePackState(ImagePackStatus.unavailable);
    }
  }

  Future<void> download() async {
    final current = await future;
    if (current.status != ImagePackStatus.missing) return;
    final downloader = await ref.read(imagePackDownloaderProvider.future);
    if (downloader == null || !ref.mounted) return;

    _cancelled = false;
    state = const AsyncData(ImagePackState(ImagePackStatus.downloading));
    var percent = 0;
    ImagePackError? error;
    try {
      await downloader.download(
        isCancelled: () => _cancelled,
        onProgress: (progress) {
          // One update per percent is plenty for the progress bar.
          final next = (progress * 100).floor();
          if (next == percent || !ref.mounted) return;
          percent = next;
          state = AsyncData(
            ImagePackState(ImagePackStatus.downloading, progress: progress),
          );
        },
      );
    } on ImagePackCancelled {
      // Finished shards stay; the next download continues from there.
    } on NoConnectionException {
      error = ImagePackError.noConnection;
    } catch (e) {
      debugPrint('Image pack download failed: $e');
      error = ImagePackError.failed;
    }
    await _reloadImages();
    if (!ref.mounted) return;
    state = AsyncData(await _stateOnDisk(downloader, error: error));
  }

  void cancel() => _cancelled = true;

  Future<void> delete() async {
    final downloader = await ref.read(imagePackDownloaderProvider.future);
    if (downloader == null) return;
    await _reloadImages(); // closes open shards before removing them
    await downloader.delete();
    if (ref.mounted) {
      state = const AsyncData(ImagePackState(ImagePackStatus.missing));
    }
  }

  Future<ImagePackState> _stateOnDisk(
    ImagePackDownloader downloader, {
    ImagePackError? error,
  }) async => await downloader.isComplete()
      ? ImagePackState(
          ImagePackStatus.ready,
          sizeBytes: await downloader.sizeOnDisk(),
        )
      : ImagePackState(ImagePackStatus.missing, error: error);

  /// Closes the image store and lets it reopen with the current files.
  Future<void> _reloadImages() async {
    try {
      await (await ref.read(bundledImageStoreProvider.future))?.close();
    } catch (_) {
      // Nothing open.
    }
    ref.invalidate(bundledImageStoreProvider);
  }
}

final imagePackProvider =
    AsyncNotifierProvider<ImagePackNotifier, ImagePackState>(
      ImagePackNotifier.new,
    );
