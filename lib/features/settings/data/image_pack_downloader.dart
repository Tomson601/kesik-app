import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../../core/app_info.dart';
import '../../../core/db/bundled_products_db.dart';
import '../../../core/network/network_exceptions.dart';

/// Thrown by [ImagePackDownloader.download] when the user cancels.
class ImagePackCancelled implements Exception {
  const ImagePackCancelled();
}

/// Downloads the optional offline product image pack (one SQLite file per
/// shard) from GitHub Releases into [directory].
///
/// Each shard is written to `<file>.part` and renamed only once it is
/// complete and looks like a SQLite database, so an interrupted download
/// never leaves a broken shard behind. Shards already on disk are skipped,
/// so a retry resumes with the next missing shard.
class ImagePackDownloader {
  ImagePackDownloader({
    required this._client,
    required this.directory,
    required this.shards,
    this.version = bundledDbVersion,
    Uri Function(int shard)? urlFor,
    this.timeout = const Duration(seconds: 30),
  }) : _urlFor = urlFor ?? imagePackUrl;

  final http.Client _client;
  final Uri Function(int shard) _urlFor;
  final String directory;
  final int shards;
  final int version;

  /// Maximum wait for the response and between received chunks.
  final Duration timeout;

  static final _sqliteHeader = 'SQLite format 3\u0000'.codeUnits;

  File _file(int shard) =>
      File(p.join(directory, bundledImagesFileName(version, shard)));

  File _part(int shard) => File('${_file(shard).path}.part');

  /// Whether every shard is on disk.
  Future<bool> isComplete() async {
    if (shards <= 0) return false;
    for (var shard = 0; shard < shards; shard++) {
      if (!await _file(shard).exists()) return false;
    }
    return true;
  }

  /// Bytes taken by the downloaded shards.
  Future<int> sizeOnDisk() async {
    var total = 0;
    for (var shard = 0; shard < shards; shard++) {
      final file = _file(shard);
      if (await file.exists()) total += await file.length();
    }
    return total;
  }

  /// Downloads the missing shards, reporting overall progress (0..1).
  ///
  /// Throws [ImagePackCancelled] when [isCancelled] returns true,
  /// [NoConnectionException] without network, [NotFoundException] when the
  /// release has no such file and [ServerException] for other failures.
  Future<void> download({
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    await Directory(directory).create(recursive: true);
    for (var shard = 0; shard < shards; shard++) {
      if (isCancelled?.call() ?? false) throw const ImagePackCancelled();
      if (!await _file(shard).exists()) {
        await _downloadShard(
          shard,
          (fraction) => onProgress?.call((shard + fraction) / shards),
          isCancelled,
        );
      }
      onProgress?.call((shard + 1) / shards);
    }
  }

  /// Removes all shards, including unfinished ones.
  Future<void> delete() async {
    for (var shard = 0; shard < shards; shard++) {
      await _deleteIfExists(_file(shard));
      await _deleteIfExists(_part(shard));
    }
  }

  Future<void> _downloadShard(
    int shard,
    void Function(double fraction) onFraction,
    bool Function()? isCancelled,
  ) async {
    final request = http.Request('GET', _urlFor(shard))
      ..headers['User-Agent'] = AppInfo.userAgent;
    final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(timeout);
    } on TimeoutException {
      throw const NoConnectionException('timeout');
    } on http.ClientException catch (e) {
      throw NoConnectionException(e.message);
    } on SocketException catch (e) {
      throw NoConnectionException(e.message);
    }

    if (response.statusCode != 200) {
      // Release the connection.
      unawaited(response.stream.drain<void>().catchError((_) {}));
      throw response.statusCode == 404
          ? NotFoundException(request.url.toString())
          : ServerException('HTTP ${response.statusCode}');
    }

    final expected = response.contentLength;
    final part = _part(shard);
    final sink = part.openWrite();
    var received = 0;
    var complete = false;
    try {
      await for (final chunk in response.stream.timeout(timeout)) {
        if (isCancelled?.call() ?? false) throw const ImagePackCancelled();
        sink.add(chunk);
        received += chunk.length;
        if (expected != null && expected > 0) onFraction(received / expected);
      }
      complete = true;
    } on TimeoutException {
      throw const NoConnectionException('timeout');
    } on http.ClientException catch (e) {
      throw NoConnectionException(e.message);
    } on SocketException catch (e) {
      throw NoConnectionException(e.message);
    } finally {
      await sink.close();
      if (!complete) await _deleteIfExists(part);
    }

    if ((expected != null && received != expected) ||
        !await _looksLikeSqlite(part)) {
      await _deleteIfExists(part);
      throw ServerException('invalid image shard $shard ($received bytes)');
    }
    await part.rename(_file(shard).path);
  }

  static Future<bool> _looksLikeSqlite(File file) async {
    final raf = await file.open();
    try {
      final header = await raf.read(_sqliteHeader.length);
      if (header.length != _sqliteHeader.length) return false;
      for (var i = 0; i < header.length; i++) {
        if (header[i] != _sqliteHeader[i]) return false;
      }
      return true;
    } finally {
      await raf.close();
    }
  }

  static Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) await file.delete();
  }
}
