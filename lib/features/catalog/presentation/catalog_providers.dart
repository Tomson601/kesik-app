import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/generic_food_catalog.dart';
import '../domain/generic_food.dart';

/// The bundled generic foods; empty if the asset cannot be read.
final genericFoodCatalogProvider = FutureProvider<GenericFoodCatalog>((
  ref,
) async {
  try {
    return GenericFoodCatalog.parse(
      await rootBundle.loadString(GenericFoodCatalog.asset),
    );
  } catch (e) {
    debugPrint('Generic foods unavailable: $e');
    return GenericFoodCatalog.empty;
  }
});

/// Foods of a category in the catalog screen (null: all).
final catalogFoodsProvider = FutureProvider.autoDispose
    .family<List<GenericFood>, FoodCategory?>((ref, category) async {
      final catalog = await ref.watch(genericFoodCatalogProvider.future);
      return catalog.browse(category);
    });
