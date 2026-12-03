import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../product/presentation/product_providers.dart';
import '../../search/presentation/search_providers.dart';
import '../data/recipe_repository.dart';
import '../domain/recipe.dart';

final recipeRepositoryProvider = FutureProvider<RecipeRepository>(
  (ref) async => RecipeRepository(await ref.watch(databaseProvider.future)),
);

/// All recipes ("Moje dania").
final recipesProvider = FutureProvider.autoDispose<List<Recipe>>((ref) async {
  final repository = await ref.watch(recipeRepositoryProvider.future);
  return repository.all();
});

final recipeProvider = FutureProvider.autoDispose.family<Recipe?, String>((
  ref,
  id,
) async {
  final repository = await ref.watch(recipeRepositoryProvider.future);
  return repository.find(id);
});

/// Saves and deletes recipes and refreshes everything showing them.
class RecipeController {
  RecipeController(this._ref);

  final Ref _ref;

  Future<void> save(Recipe recipe) async {
    final repository = await _ref.read(recipeRepositoryProvider.future);
    await repository.save(recipe);
    _refresh(recipe.id);
  }

  Future<void> delete(String id) async {
    final repository = await _ref.read(recipeRepositoryProvider.future);
    await repository.delete(id);
    _refresh(id);
  }

  void _refresh(String id) {
    _ref
      ..invalidate(recipesProvider)
      ..invalidate(recipeProvider(id))
      ..invalidate(productProvider(id))
      ..invalidate(productSearchProvider);
  }
}

final recipeControllerProvider = Provider<RecipeController>(
  RecipeController.new,
);
