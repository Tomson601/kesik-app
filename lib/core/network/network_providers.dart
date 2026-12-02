import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'off_client.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final offClientProvider = Provider<OffClient>(
  (ref) => OffClient(ref.watch(httpClientProvider)),
);
