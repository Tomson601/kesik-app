import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../../core/widgets/pick_photo.dart';
import '../../catalog/presentation/catalog_screen.dart';
import '../../diary/domain/meal_type.dart';
import '../../product/presentation/product_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../domain/food_prediction.dart';
import 'food_recognition_providers.dart';

/// Takes or picks a photo of a dish and opens the recognition screen.
Future<void> recognizeDish(
  BuildContext context,
  WidgetRef ref, {
  MealType? mealType,
  DateTime? planDate,
  bool replace = false,
}) async {
  final path = await pickPhoto(context, ref, hint: S.dishPhotoHint);
  if (path == null || !context.mounted) return;
  final route = MaterialPageRoute<void>(
    builder: (_) => FoodRecognitionScreen(
      imagePath: path,
      mealType: mealType,
      planDate: planDate,
    ),
  );
  final navigator = Navigator.of(context);
  if (replace) {
    await navigator.pushReplacement(route);
  } else {
    await navigator.push(route);
  }
}

/// Shows what the model sees on the photo; the user picks the dish and
/// confirms the amount on the product screen.
class FoodRecognitionScreen extends ConsumerWidget {
  const FoodRecognitionScreen({
    super.key,
    required this.imagePath,
    this.mealType,
    this.planDate,
  });

  /// Below this the best suggestion is shown as uncertain.
  static const confidentFrom = 0.35;

  final String imagePath;
  final MealType? mealType;
  final DateTime? planDate;

  void _openProduct(BuildContext context, String productId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductScreen(
          barcode: productId,
          mealType: mealType,
          planDate: planDate,
        ),
      ),
    );
  }

  void _search(BuildContext context) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => SearchScreen(mealType: mealType, planDate: planDate),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final result = ref.watch(recognitionProvider(imagePath));

    return Scaffold(
      appBar: AppBar(title: const Text(S.dishRecognition)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.file(File(imagePath), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          ...switch (result) {
            AsyncData(:final value) when value.suggestions.isEmpty => [
              Text(S.dishNotRecognized, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                value.predictions.isEmpty
                    ? S.dishNotRecognizedBody
                    : S.dishUnknownToCatalog(value.predictions.first.label),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            AsyncData(:final value) => [
              Text(S.dishSuggestions, style: theme.textTheme.titleMedium),
              if (value.suggestions.first.confidence < confidentFrom) ...[
                const SizedBox(height: 4),
                Text(
                  S.dishUncertain,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              for (final s in value.suggestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GenericFoodTile(
                    food: s.food,
                    onTap: () => _openProduct(context, s.food.productId),
                    trailing: _Confidence(s),
                  ),
                ),
            ],
            AsyncError(:final error) => [
              Text(S.dishRecognitionError, style: theme.textTheme.titleMedium),
              Text('$error', style: theme.textTheme.bodySmall),
            ],
            _ => [
              const Row(
                children: [
                  SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  SizedBox(width: 12),
                  Text(S.dishRecognizing),
                ],
              ),
            ],
          },
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _search(context),
            icon: const Icon(Icons.search_rounded),
            label: const Text(S.dishSearchInstead),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => recognizeDish(
              context,
              ref,
              mealType: mealType,
              planDate: planDate,
              replace: true,
            ),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text(S.dishOtherPhoto),
          ),
          const SizedBox(height: 8),
          Text(
            S.dishRecognitionNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Confidence extends StatelessWidget {
  const _Confidence(this.suggestion);

  final DishSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      '${(suggestion.confidence * 100).clamp(1, 99).round()}%',
      style: theme.textTheme.titleMedium?.copyWith(
        color: theme.colorScheme.primary,
      ),
    );
  }
}
