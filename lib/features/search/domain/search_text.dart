const _foldMap = {
  'ą': 'a', 'ć': 'c', 'ę': 'e', 'ł': 'l', 'ń': 'n', 'ó': 'o', 'ś': 's', //
  'ź': 'z', 'ż': 'z', 'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', //
  'å': 'a', 'č': 'c', 'ç': 'c', 'ď': 'd', 'é': 'e', 'è': 'e', 'ê': 'e', //
  'ë': 'e', 'ě': 'e', 'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ň': 'n', //
  'ñ': 'n', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ő': 'o', 'ř': 'r', //
  'š': 's', 'ß': 'ss', 'ť': 't', 'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ů': 'u', 'ű': 'u', 'ý': 'y', 'ÿ': 'y', 'ž': 'z',
};

final _nonAlnum = RegExp(r'[^a-z0-9]+');

/// Lowercase, without diacritics and punctuation, single spaces.
///
/// Must stay in sync with `normalize()` in
/// tool/product_db/build_product_db.py, which precomputes `search_text`.
String normalizeForSearch(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_foldMap[char] ?? char);
  }
  return buffer.toString().replaceAll(_nonAlnum, ' ').trim();
}

/// Search tokens of a user query ("Jogurt  pitny" -> ["jogurt", "pitny"]).
List<String> searchTokens(String query) =>
    normalizeForSearch(query).split(' ').where((t) => t.isNotEmpty).toList();
