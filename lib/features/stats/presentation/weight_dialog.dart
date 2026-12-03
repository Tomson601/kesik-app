import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/strings.dart';
import '../../profile/domain/goal_calculator.dart';
import 'stats_providers.dart';

/// Asks for today's weight, saves it and offers to recalculate the goal.
Future<void> recordWeight(BuildContext context, WidgetRef ref) async {
  final latest = await ref.read(latestWeightProvider.future);
  if (!context.mounted) return;
  final kg = await showDialog<double>(
    context: context,
    builder: (_) => _WeightDialog(initial: latest?.kg),
  );
  if (kg == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final controller = ref.read(weightControllerProvider);
  final update = await controller.save(kg);
  if (update == null || !context.mounted) {
    messenger.showSnackBar(const SnackBar(content: Text(S.weightSaved)));
    return;
  }
  final apply = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(S.goalUpdateTitle),
      content: Text(
        S.goalUpdateBody(
          formatKcal(update.current.kcal),
          formatKcal(update.profile.goals?.kcal),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(S.keepGoal),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(S.goalUpdateApply),
        ),
      ],
    ),
  );
  if (apply ?? false) {
    await controller.applyGoalUpdate(update);
    messenger.showSnackBar(const SnackBar(content: Text(S.goalUpdated)));
  } else {
    messenger.showSnackBar(const SnackBar(content: Text(S.weightSaved)));
  }
}

class _WeightDialog extends StatefulWidget {
  const _WeightDialog({this.initial});

  final double? initial;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final _controller = TextEditingController(
    text: widget.initial == null ? '' : formatNumber(widget.initial!),
  );

  double? get _kg {
    final value = parseNullableDouble(_controller.text);
    if (value == null ||
        value < BodyLimits.minWeight ||
        value > BodyLimits.maxWeight) {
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
    final kg = _kg;
    if (kg != null) Navigator.of(context).pop(kg);
  }

  @override
  Widget build(BuildContext context) {
    final kg = _kg;
    return AlertDialog(
      title: const Text(S.weightDialogTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
        decoration: InputDecoration(
          labelText: S.weightField,
          suffixText: S.kg,
          errorText: kg == null && _controller.text.isNotEmpty
              ? S.invalidRange(
                  BodyLimits.minWeight.toInt(),
                  BodyLimits.maxWeight.toInt(),
                  S.kg,
                )
              : null,
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: kg == null ? null : _submit,
          child: const Text(S.save),
        ),
      ],
    );
  }
}
