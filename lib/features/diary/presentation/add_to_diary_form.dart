import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/product.dart';
import '../../../core/strings.dart';
import '../domain/diary_date.dart';
import '../domain/diary_entry.dart';
import '../domain/meal_type.dart';
import '../domain/nutrition_calc.dart';
import 'diary_providers.dart';

/// Portion size + meal type form that adds [product] to the selected day.
class AddToDiaryForm extends ConsumerStatefulWidget {
  const AddToDiaryForm({super.key, required this.product, this.onAdded});

  final Product product;
  final VoidCallback? onAdded;

  @override
  ConsumerState<AddToDiaryForm> createState() => _AddToDiaryFormState();
}

class _AddToDiaryFormState extends ConsumerState<AddToDiaryForm> {
  static const _maxGrams = 5000.0;

  final _gramsController = TextEditingController(text: '100');
  late MealType _mealType = defaultMealTypeFor(DateTime.now());
  bool _saving = false;

  double? get _grams {
    final value = parseNullableDouble(_gramsController.text);
    if (value == null || value <= 0 || value > _maxGrams) return null;
    return value;
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final grams = _grams;
    if (grams == null || _saving) return;
    setState(() => _saving = true);
    final product = widget.product;
    try {
      await ref
          .read(diaryControllerProvider)
          .add(
            DiaryEntry(
              barcode: product.barcode,
              productName: product.name ?? S.unnamedProduct,
              grams: grams,
              mealType: _mealType,
              date: diaryDateKey(ref.read(selectedDateProvider)),
              createdAt: DateTime.now(),
              per100: product.nutriments,
            ),
          );
      widget.onAdded?.call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.genericError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grams = _grams;
    final portionKcal = grams == null
        ? null
        : scaleTo(widget.product.nutriments.kcal, grams);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _gramsController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(
            labelText: S.portionGrams,
            border: const OutlineInputBorder(),
            errorText: grams == null ? S.invalidGrams : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<MealType>(
          initialValue: _mealType,
          decoration: const InputDecoration(
            labelText: S.meal,
            border: OutlineInputBorder(),
          ),
          items: [
            for (final type in MealType.values)
              DropdownMenuItem(value: type, child: Text(S.mealType(type))),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _mealType = value);
          },
        ),
        const SizedBox(height: 12),
        Text(
          '${S.portionPreview}: ${formatKcal(portionKcal)}',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: grams == null || _saving ? null : _save,
          icon: const Icon(Icons.add),
          label: const Text(S.addToDiary),
        ),
      ],
    );
  }
}
