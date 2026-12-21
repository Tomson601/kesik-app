import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_info.dart';
import 'network_exceptions.dart';

/// Thin HTTP client for the Open Food Facts API v2.
///
/// Returns raw JSON; parsing lives in the product feature.
class OffClient {
  OffClient(this._http, {this.timeout = const Duration(seconds: 10)});

  final http.Client _http;
  final Duration timeout;

  static const host = 'world.openfoodfacts.org';

  /// Only the fields the app actually uses.
  static const productFields = [
    'product_name',
    'product_name_pl',
    'brands',
    'ingredients_text_pl',
    'ingredients_text',
    'nutriments',
    'image_front_small_url',
    'product_quantity',
    'product_quantity_unit',
    'serving_quantity',
    'serving_quantity_unit',
    'categories_tags',
    'stores_tags',
  ];

  static Uri productUri(String barcode) => Uri.https(
    host,
    '/api/v2/product/$barcode.json',
    {'fields': productFields.join(',')},
  );

  /// Fetches the raw product response for [barcode].
  ///
  /// Throws [NoConnectionException], [NotFoundException] or [ServerException].
  Future<Map<String, dynamic>> getProductJson(String barcode) async {
    final http.Response response;
    try {
      response = await _http
          .get(
            productUri(barcode),
            headers: {
              'User-Agent': AppInfo.userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const NoConnectionException('timeout');
    } on http.ClientException catch (e) {
      throw NoConnectionException(e.message);
    }

    if (response.statusCode == 404) {
      throw NotFoundException(barcode);
    }
    if (response.statusCode != 200) {
      throw ServerException('HTTP ${response.statusCode}');
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // handled below
    }
    throw const ServerException('invalid JSON');
  }
}
