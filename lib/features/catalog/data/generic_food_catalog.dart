import 'dart:convert';

import '../../search/domain/search_text.dart';
import '../domain/generic_food.dart';

/// The bundled generic foods (assets/db/generic_foods.json), built by
/// tool/generic_foods/build_generic_foods.py.
class GenericFoodCatalog {
  GenericFoodCatalog(this.foods, {this.sources = const {}})
    : _byId = {for (final f in foods) f.id: f},
      _byLabel = {
        for (final f in foods)
          for (final label in f.labels) label: f,
      },
      _searchText = {
        for (final f in foods)
          f.id: normalizeForSearch('${f.name} ${f.brand ?? ''}'),
      };

  static const asset = 'assets/db/generic_foods.json';

  static final empty = GenericFoodCatalog(const []);

  factory GenericFoodCatalog.parse(String json) {
    final data = jsonDecode(json) as Map<String, dynamic>;
    return GenericFoodCatalog(
      [
        for (final f in data['foods'] as List)
          GenericFood.fromJson(f as Map<String, dynamic>),
      ],
      sources: {
        for (final e in (data['sources'] as Map? ?? const {}).entries)
          e.key as String: e.value as String,
      },
    );
  }

  final List<GenericFood> foods;

  /// Data source descriptions by key (shown in "O aplikacji").
  final Map<String, String> sources;

  final Map<String, GenericFood> _byId;
  final Map<String, GenericFood> _byLabel;
  final Map<String, String> _searchText;

  GenericFood? byId(String id) => _byId[id];

  /// The food for a product id like `g:pierogi`.
  GenericFood? byProductId(String productId) => isGenericProductId(productId)
      ? _byId[productId.substring(genericProductIdPrefix.length)]
      : null;

  /// The food a recognition model class means, if any.
  GenericFood? byLabel(String label) => _byLabel[label];

  /// Categories that have foods, in display order.
  List<FoodCategory> get categories => FoodCategory.values
      .where((c) => foods.any((f) => f.category == c))
      .toList();

  /// Foods of [category] (all when null), sorted by name.
  List<GenericFood> browse([FoodCategory? category]) {
    final list = [
      for (final f in foods)
        if (category == null || f.category == category) f,
    ];
    return list
      ..sort((a, b) => _searchText[a.id]!.compareTo(_searchText[b.id]!));
  }

  /// Foods matching every token, as a substring of the name / brand or by
  /// base form via [lemmas] (token -> its lemmas, e.g. "jablka" ->
  /// {"jablko"}). Names starting with the first token come first.
  ///
  /// With [store] only that store's foods; then an empty [tokens] lists all
  /// of them.
  List<GenericFood> search(
    List<String> tokens, {
    Map<String, Set<String>> lemmas = const {},
    int limit = 20,
    String? store,
  }) {
    if (tokens.isEmpty && store == null) return const [];
    bool matches(String text) {
      final words = text.split(' ').toSet();
      return tokens.every(
        (t) =>
            text.contains(t) ||
            (lemmas[t] ?? const <String>{}).any(words.contains),
      );
    }

    final hits = [
      for (final f in foods)
        if ((store == null || f.store == store) && matches(_searchText[f.id]!))
          f,
    ];
    final first = tokens.isEmpty ? '' : tokens.first;
    int rank(GenericFood f) => _searchText[f.id]!.startsWith(first) ? 0 : 1;
    hits.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0
          ? byRank
          : _searchText[a.id]!.compareTo(_searchText[b.id]!);
    });
    return hits.take(limit).toList();
  }
}
