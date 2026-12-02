import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kesik/core/app_info.dart';
import 'package:kesik/core/network/network_exceptions.dart';
import 'package:kesik/core/network/off_client.dart';

void main() {
  test('sends User-Agent and requests only needed fields', () async {
    late http.Request captured;
    final client = OffClient(
      MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode({'status': 1, 'product': {}}), 200);
      }),
    );

    await client.getProductJson('123');

    expect(captured.headers['User-Agent'], AppInfo.userAgent);
    expect(captured.url.host, 'world.openfoodfacts.org');
    expect(captured.url.path, '/api/v2/product/123.json');
    expect(captured.url.queryParameters['fields'], contains('nutriments'));
  });

  test('404 -> NotFoundException', () {
    final client = OffClient(
      MockClient((_) async => http.Response('{"status":0}', 404)),
    );
    expect(client.getProductJson('1'), throwsA(isA<NotFoundException>()));
  });

  test('500 -> ServerException', () {
    final client = OffClient(MockClient((_) async => http.Response('', 500)));
    expect(client.getProductJson('1'), throwsA(isA<ServerException>()));
  });

  test('connection error -> NoConnectionException', () {
    final client = OffClient(
      MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(client.getProductJson('1'), throwsA(isA<NoConnectionException>()));
  });

  test('invalid JSON -> ServerException', () {
    final client = OffClient(
      MockClient((_) async => http.Response('<html>', 200)),
    );
    expect(client.getProductJson('1'), throwsA(isA<ServerException>()));
  });
}
