import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/nutrition_unit.dart';
import '../../../core/strings.dart';
import '../../diary/domain/quick_portions.dart';
import '../domain/recipe.dart';

/// Asks how much of an ingredient goes into a recipe. Returns the amount,
/// or null when cancelled.
Future<double?> showIngredientAmountDialog(
  BuildContext context, {
  required String name,
  required NutritionUnit unit,
  List<QuickPortion> portions = const [],
  double? initial,
}) => showDialog<double>(
  context: context,
  builder: (_) => _IngredientAmountDialog(
    name: name,
    unit: unit,
    portions: portions,
    initial: initial,
  ),
);

class _IngredientAmountDialog extends StatefulWidget {
  const _IngredientAmountDialog({
    required this.name,
    required this.unit,
    required this.portions,
    this.initial,
  });

  final String name;
  final NutritionUnit unit;
  final List<QuickPortion> portions;
  final double? initial;

  @override
  State<_IngredientAmountDialog> createState() =>
      _IngredientAmountDialogState();
}

class _IngredientAmountDialogState extends State<_IngredientAmountDialog> {
  late final _controller = TextEditingController(
    text: widget.initial == null ? '' : formatNumber(widget.initial!),
  );

  double? get _amount {
    final value = parseNullableDouble(_controller.text);
    if (value == null || value <= 0 || value > RecipeLimits.itemAmount) {
      return null;
    }
    return value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = _amount;
    if (amount != null) Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final amount = _amount;
    return AlertDialog(
      title: Text(widget.name, maxLines: 3, overflow: TextOverflow.ellipsis),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.portions.length > 1) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in widget.portions)
                  ChoiceChip(
                    label: Text(formatAmount(p.amount, widget.unit)),
                    selected: amount == p.amount,
                    onSelected: (_) => setState(
                      () => _controller.text = formatNumber(p.amount),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: InputDecoration(
              labelText: S.amountLabel(widget.unit),
              suffixText: widget.unit.symbol,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: amount == null ? null : _submit,
          child: const Text(S.ok),
        ),
      ],
    );
  }
}
