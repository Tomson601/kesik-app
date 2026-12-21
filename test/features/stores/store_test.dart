import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/search/domain/search_text.dart';
import 'package:kesik/features/stores/domain/store.dart';

void main() {
  group('stores', () {
    test('match tool/product_db/stores.json (offline DB build)', () {
      final data = jsonDecode(
        File('tool/product_db/stores.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final json = data['stores'] as List;
      expect([for (final s in json) s['id']], [for (final s in stores) s.id]);
      for (final s in json) {
        final store = storeById(s['id'] as String)!;
        expect(store.aliases, s['aliases'], reason: store.id);
        expect(store.brands, s['brands'], reason: store.id);
      }
      expect(ignoredStoreNames, data['ignore']);
    });

    test('have unique ids, short labels and normalized names', () {
      expect(stores.map((s) => s.id).toSet(), hasLength(stores.length));
      final brands = [for (final s in stores) ...s.brands];
      expect(brands.toSet(), hasLength(brands.length));
      for (final s in stores) {
        expect(s.short.length, inInclusiveRange(1, 2), reason: s.id);
        expect(s.aliases, isNotEmpty, reason: s.id);
        for (final name in [...s.aliases, ...s.brands]) {
          expect(normalizeForSearch(name), name, reason: s.id);
        }
      }
    });
  });

  group('matchStores', () {
    test('finds stores by name, also with a city or "polska"', () {
      expect(
        matchStores(storeNames: ['Żabka', 'Lidl Polska', 'carrefour-express']),
        ['zabka', 'lidl', 'carrefour'],
      );
      expect(matchStores(storeNames: ['Delikatesy Centrum']), ['centrum']);
      expect(matchStores(storeNames: ['Stacja BP']), ['bp']);
    });

    test('ignores unknown stores and other chains with similar names', () {
      expect(matchStores(storeNames: ['Tesco', 'Rossmann', 'Centrum']), []);
      expect(
        matchStores(storeNames: ['Netto MD', 'netto-marken-discount']),
        [],
      );
      expect(matchStores(storeNames: ['Netto']), ['netto']);
      expect(matchStores(storeNames: ['bpx']), []);
    });

    test('finds stores by private-label brand', () {
      expect(matchStores(brands: ['Pilos']), ['lidl']);
      expect(matchStores(brands: ['Szamamm', 'Żabka']), ['zabka']);
      expect(matchStores(brands: ['Fin Carré']), ['lidl']);
      expect(matchStores(brands: ['Mięsne Specjały']), ['aldi']);
      expect(matchStores(brands: ['Krasula']), ['dino']);
      expect(matchStores(brands: ['Mlekovita']), []);
    });

    test('returns each store once, in display order', () {
      expect(
        matchStores(storeNames: ['Lidl', 'Biedronka'], brands: ['Pilos']),
        ['biedronka', 'lidl'],
      );
    });
  });

  test('store ids round-trip through the database text', () {
    expect(parseStoreIds('zabka,lidl'), ['zabka', 'lidl']);
    expect(parseStoreIds(null), isEmpty);
    expect(parseStoreIds(''), isEmpty);
    expect(joinStoreIds(['zabka', 'lidl']), 'zabka,lidl');
    expect(joinStoreIds(const []), isNull);
    expect(storesFor(['lidl', 'unknown', 'zabka']).map((s) => s.id), [
      'zabka',
      'lidl',
    ]);
  });
}
