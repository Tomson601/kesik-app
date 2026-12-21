import '../../search/domain/search_text.dart';

/// A shop chain or fuel station shown as a small badge next to products.
///
/// The list (ids, aliases, private-label brands) must match
/// tool/product_db/stores.json, which the offline database is built from;
/// test/features/stores/store_test.dart checks that.
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.short,
    required this.color,
    required this.textColor,
    this.aliases = const [],
    this.brands = const [],
  });

  final String id;
  final String name;

  /// Text on the badge (1–2 letters).
  final String short;

  /// Badge background and text, ARGB.
  final int color;
  final int textColor;

  /// Normalized names in the Open Food Facts `stores` field.
  final List<String> aliases;

  /// Normalized private-label brands listed on the chain's own website.
  final List<String> brands;

  @override
  String toString() => 'Store($id)';
}

/// All stores, in display order.
const stores = <Store>[
  Store(
    id: 'zabka',
    name: 'Żabka',
    short: 'Ż',
    color: 0xFF00963F,
    textColor: 0xFFFFFFFF,
    aliases: ['zabka', 'zabka nano'],
    brands: [
      'zabka',
      'good mood',
      'szamamm',
      'tomcio paluch',
      'dobra karma',
      'wycisk',
      'foodini',
      's what a shot',
      'haps',
      'od nowa',
    ],
  ),
  Store(
    id: 'biedronka',
    name: 'Biedronka',
    short: 'B',
    color: 0xFFE2001A,
    textColor: 0xFFFFFFFF,
    aliases: ['biedronka'],
    brands: ['biedronka'],
  ),
  Store(
    id: 'lidl',
    name: 'Lidl',
    short: 'L',
    color: 0xFF0050AA,
    textColor: 0xFFFFF000,
    aliases: ['lidl'],
    brands: [
      'lidl',
      'alesto',
      'argus',
      'bellarom',
      'baresa',
      'bon gelati',
      'crownfield',
      'cukiernia lidla',
      'piekarnia lidla',
      'fin carre',
      'freeway',
      'freshona',
      'j d gross',
      'perlenbacher',
      'pikok',
      'pilos',
      'piratki',
      'pure taste',
      'saguaro',
      'solevita',
    ],
  ),
  Store(
    id: 'aldi',
    name: 'Aldi',
    short: 'A',
    color: 0xFF1E3B8A,
    textColor: 0xFFFFFFFF,
    aliases: ['aldi'],
    brands: [
      'aldi',
      'milsani',
      'choceur',
      'all seasons',
      'albona',
      'asia green garden',
      'back family',
      'barissimo',
      'bellasan',
      'biscotto',
      'daliycious',
      'dobre plony',
      'delikato',
      'golden bridge',
      'golden seafood',
      'gourmet finest cuisine',
      'grandessa',
      'la finesse',
      'le gusto',
      'lyttos',
      'miesne specjaly',
      'moser roth',
      'my vay',
      'mucci',
      'rio d oro',
      'sun snacks',
      'sweet land',
      'wesoly kurnik',
      'wedliniarnia',
    ],
  ),
  Store(
    id: 'kaufland',
    name: 'Kaufland',
    short: 'K',
    color: 0xFFE10915,
    textColor: 0xFFFFFFFF,
    aliases: ['kaufland'],
    brands: ['kaufland'],
  ),
  Store(
    id: 'carrefour',
    name: 'Carrefour',
    short: 'C',
    color: 0xFF004E9F,
    textColor: 0xFFFFFFFF,
    aliases: ['carrefour'],
    brands: [
      'carrefour',
      'carrefour bio',
      'carrefour classic',
      'carrefour extra',
      'carrefour sensation',
      'carrefour veggie',
      'carrefour kids',
    ],
  ),
  Store(
    id: 'auchan',
    name: 'Auchan',
    short: 'Au',
    color: 0xFFD6001C,
    textColor: 0xFFFFFFFF,
    aliases: ['auchan'],
    brands: ['auchan', 'auchan bio'],
  ),
  Store(
    id: 'netto',
    name: 'Netto',
    short: 'N',
    color: 0xFFFFE500,
    textColor: 0xFF000000,
    aliases: ['netto'],
    brands: [
      'happy vege',
      'sereno',
      'prosto z pieca',
      'z zieleniaka',
      'millu',
      'miletto',
      'la campagna',
      'od kokoszki',
    ],
  ),
  Store(
    id: 'dino',
    name: 'Dino',
    short: 'D',
    color: 0xFFC8102E,
    textColor: 0xFFFFFFFF,
    aliases: ['dino', 'market dino', 'dino polska'],
    brands: [
      'agro rydzyna',
      'aqua fruta',
      'aqua zdroj',
      'bakaliowy snack',
      'bakaliowy targ',
      'big snack',
      'bistro smaku',
      'browarne',
      'bystry zdroj',
      'cukiernia smaku',
      'deliss',
      'delizki',
      'fabrico gusto',
      'fruzi kids',
      'govita',
      'ice fun',
      'krasula',
      'kuchnia smaku',
      'mrozny ogrod',
      'natural meal',
      'proup',
      'suszone z natury',
      'warzyw moc',
      'wedzarnia smaku',
      'zlote lany',
    ],
  ),
  Store(
    id: 'stokrotka',
    name: 'Stokrotka',
    short: 'S',
    color: 0xFF5AA02C,
    textColor: 0xFFFFFFFF,
    aliases: ['stokrotka'],
    brands: ['delito'],
  ),
  Store(
    id: 'lewiatan',
    name: 'Lewiatan',
    short: 'Lw',
    color: 0xFFF07D00,
    textColor: 0xFFFFFFFF,
    aliases: ['lewiatan'],
    brands: [
      'ale dobre',
      'baila',
      'bakalje',
      'pani kuki',
      'vegelogy',
      'wyborne wedliny',
      'prosto z mleka',
      'cream it',
      'goldbrayner',
    ],
  ),
  Store(
    id: 'intermarche',
    name: 'Intermarché',
    short: 'I',
    color: 0xFFE3001B,
    textColor: 0xFFFFFFFF,
    aliases: ['intermarche'],
  ),
  Store(
    id: 'polomarket',
    name: 'Polomarket',
    short: 'P',
    color: 0xFF009640,
    textColor: 0xFFFFFFFF,
    aliases: ['polomarket', 'polo market'],
  ),
  Store(
    id: 'centrum',
    name: 'Delikatesy Centrum',
    short: 'DC',
    color: 0xFF00843D,
    textColor: 0xFFFFFFFF,
    aliases: ['delikatesy centrum'],
  ),
  Store(
    id: 'spolem',
    name: 'Społem',
    short: 'Sp',
    color: 0xFF005BAC,
    textColor: 0xFFFFFFFF,
    aliases: ['spolem', 'pss spolem'],
  ),
  Store(
    id: 'orlen',
    name: 'Orlen',
    short: 'O',
    color: 0xFFD6001C,
    textColor: 0xFFFFFFFF,
    aliases: ['orlen', 'pkn orlen', 'stop cafe', 'orlen stop cafe'],
    brands: ['orlen', 'stop cafe'],
  ),
  Store(
    id: 'circlek',
    name: 'Circle K',
    short: 'CK',
    color: 0xFFDA291C,
    textColor: 0xFFFFFFFF,
    aliases: ['circle k', 'circlek'],
    brands: ['circle k'],
  ),
  Store(
    id: 'bp',
    name: 'BP',
    short: 'bp',
    color: 0xFF009900,
    textColor: 0xFFFFE600,
    aliases: ['bp', 'stacja bp'],
    brands: ['wild bean cafe'],
  ),
  Store(
    id: 'shell',
    name: 'Shell',
    short: 'Sh',
    color: 0xFFFFD500,
    textColor: 0xFFDD1D21,
    aliases: ['shell'],
    brands: ['shell cafe'],
  ),
];

final _byId = {for (final s in stores) s.id: s};

Store? storeById(String id) => _byId[id];

/// Known stores for [ids], in display order; unknown ids are skipped.
List<Store> storesFor(Iterable<String> ids) {
  final wanted = ids.toSet();
  return [
    for (final s in stores)
      if (wanted.contains(s.id)) s,
  ];
}

/// Store names that start like an alias but belong to another chain
/// (German Netto Marken-Discount); `ignore` in stores.json.
const ignoredStoreNames = ['netto md', 'netto marken discount'];

final Map<String, String?> _aliases = {
  for (final name in ignoredStoreNames) name: null,
  for (final s in stores)
    for (final a in s.aliases) a: s.id,
};

final _brands = {
  for (final s in stores)
    for (final b in s.brands) b: s.id,
};

/// Store ids for a product from its OFF store names (`stores` text split on
/// commas, or `stores_tags` such as `lidl-polska`) and its brands. Mirrors
/// `match_stores` in tool/product_db/build_product_db.py.
List<String> matchStores({
  Iterable<String> storeNames = const [],
  Iterable<String> brands = const [],
}) {
  final found = <String>{};
  for (final name in storeNames) {
    final words = normalizeForSearch(name).split(' ');
    for (var n = words.length; n > 0; n--) {
      final prefix = words.take(n).join(' ');
      if (_aliases.containsKey(prefix)) {
        final id = _aliases[prefix];
        if (id != null) found.add(id);
        break;
      }
    }
  }
  for (final brand in brands) {
    final id = _brands[normalizeForSearch(brand)];
    if (id != null) found.add(id);
  }
  return [
    for (final s in stores)
      if (found.contains(s.id)) s.id,
  ];
}

/// Parses the comma separated store ids stored in the databases.
List<String> parseStoreIds(Object? value) {
  if (value is! String || value.isEmpty) return const [];
  return [
    for (final id in value.split(','))
      if (id.isNotEmpty) id,
  ];
}

/// Inverse of [parseStoreIds]; null when there are no stores.
String? joinStoreIds(List<String> ids) => ids.isEmpty ? null : ids.join(',');
