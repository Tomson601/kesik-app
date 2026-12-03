import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kesik/core/network/network_exceptions.dart';
import 'package:kesik/features/settings/data/image_pack_downloader.dart';
import 'package:path/path.dart' as p;

/// Fake shard: a valid SQLite header followed by [size] filler bytes.
List<int> shardBytes(int shard, {int size = 1000}) => [
  ...'SQLite format 3\u0000'.codeUnits,
  ...List.filled(size, shard),
];

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('kesik_pack'));
  tearDown(() => dir.delete(recursive: true));

  Uri url(int shard) => Uri.parse('https://example.test/s$shard.db');

  ImagePackDownloader downloader(http.Client client, {int shards = 2}) =>
      ImagePackDownloader(
        client: client,
        directory: dir.path,
        shards: shards,
        version: 7,
        urlFor: url,
      );

  /// Serves shardBytes(i) for /s<i>.db in 100-byte chunks.
  MockClient server({
    Set<int> failing = const {},
    int status = 200,
    List<String>? requested,
  }) => MockClient.streaming((request, _) async {
    requested?.add(request.url.path);
    final shard = int.parse(RegExp(r'\d+').firstMatch(request.url.path)![0]!);
    if (status != 200) {
      return http.StreamedResponse(const Stream.empty(), status);
    }
    if (failing.contains(shard)) {
      throw http.ClientException('Connection reset', request.url);
    }
    final bytes = shardBytes(shard);
    return http.StreamedResponse(
      Stream.fromIterable([
        for (var i = 0; i < bytes.length; i += 100)
          bytes.sublist(i, (i + 100).clamp(0, bytes.length)),
      ]),
      200,
      contentLength: bytes.length,
    );
  });

  List<String> filesOnDisk() =>
      dir.listSync().map((f) => p.basename(f.path)).toList()..sort();

  test(
    'downloads every shard with progress and the right file names',
    () async {
      final progress = <double>[];
      final pack = downloader(server());
      expect(await pack.isComplete(), isFalse);

      await pack.download(onProgress: progress.add);

      expect(filesOnDisk(), [
        'products_pl_images_v7_0.db',
        'products_pl_images_v7_1.db',
      ]);
      expect(await pack.isComplete(), isTrue);
      expect(await pack.sizeOnDisk(), 2 * shardBytes(0).length);
      expect(
        File(p.join(dir.path, 'products_pl_images_v7_1.db')).readAsBytesSync(),
        shardBytes(1),
      );
      expect(progress.last, 1.0);
      expect(progress, orderedEquals([...progress]..sort()));
    },
  );

  test('skips shards already downloaded', () async {
    final requested = <String>[];
    await downloader(server(failing: {1})).download().catchError((_) {});
    await downloader(server(requested: requested)).download();
    expect(requested, ['/s1.db']);
  });

  test('a dropped connection leaves no partial file', () async {
    final pack = downloader(server(failing: {1}));
    await expectLater(pack.download(), throwsA(isA<NoConnectionException>()));
    expect(filesOnDisk(), ['products_pl_images_v7_0.db']);
    expect(await pack.isComplete(), isFalse);
  });

  test('a truncated body is rejected', () async {
    final client = MockClient.streaming(
      (request, _) async => http.StreamedResponse(
        Stream.value(shardBytes(0).sublist(0, 500)),
        200,
        contentLength: shardBytes(0).length,
      ),
    );
    await expectLater(
      downloader(client, shards: 1).download(),
      throwsA(isA<ServerException>()),
    );
    expect(filesOnDisk(), isEmpty);
  });

  test('a body that is not a SQLite file is rejected', () async {
    final client = MockClient(
      (request) async => http.Response('<html>not found</html>', 200),
    );
    await expectLater(
      downloader(client, shards: 1).download(),
      throwsA(isA<ServerException>()),
    );
    expect(filesOnDisk(), isEmpty);
  });

  test('a missing release file is reported as not found', () async {
    await expectLater(
      downloader(server(status: 404)).download(),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('cancel stops the download and removes the partial file', () async {
    var cancelled = false;
    final pack = downloader(server());
    await expectLater(
      pack.download(
        isCancelled: () => cancelled,
        onProgress: (p) => cancelled = p > 0.6,
      ),
      throwsA(isA<ImagePackCancelled>()),
    );
    expect(filesOnDisk(), ['products_pl_images_v7_0.db']);
  });

  test('delete removes shards and partial files', () async {
    final pack = downloader(server());
    await pack.download();
    File(p.join(dir.path, 'products_pl_images_v7_1.db.part'))
        .writeAsStringSync('x');
    File(p.join(dir.path, 'other.db')).writeAsStringSync('x');

    await pack.delete();

    expect(filesOnDisk(), ['other.db']);
    expect(await pack.isComplete(), isFalse);
  });
}
