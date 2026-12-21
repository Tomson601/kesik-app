import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/json_utils.dart';
import '../../../core/models/product.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/diary_date.dart';
import '../domain/diary_entry.dart';
import '../domain/meal_type.dart';
import '../domain/nutrition_calc.dart';
import '../domain/quick_portions.dart';
import '../../planner/presentation/planner_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import 'diary_providers.dart';

/// Amount + meal type form that adds [product] to the selected day, or
/// plans it for a day.
///
/// With [planDate] the main action adds to the plan on that day; otherwise
/// it adds to the diary and a second button plans it for a picked day.
class AddToDiaryForm extends ConsumerStatefulWidget {
  const AddToDiaryForm({
    super.key,
    required this.product,
    this.initialMealType,
    this.planDate,
    this.onAdded,
    this.onPlanned,
  });

  final Product product;
  final MealType? initialMealType;
  final DateTime? planDate;
  final VoidCallback? onAdded;
  final void Function(DateTime day)? onPlanned;

  @override
  ConsumerState<AddToDiaryForm> createState() => _AddToDiaryFormState();
}

class _AddToDiaryFormState extends ConsumerState<AddToDiaryForm> {
  static const _maxAmount = 5000.0;

  final _amountController = TextEditingController(text: '100');
  late MealType _mealType =
      widget.initialMealType ??
      ref
          .read(currentSettingsProvider)
          .visibleOr(defaultMealTypeFor(DateTime.now()));
  bool _saving = false;

  /// How many times the amount is eaten, e.g. 2 slices.
  double _count = 1;

  /// One portion, as typed or picked.
  double? get _baseAmount {
    final value = parseNullableDouble(_amountController.text);
    if (value == null || value <= 0) return null;
    return value;
  }

  /// What is saved: one portion × count.
  double? get _amount {
    final base = _baseAmount;
    if (base == null) return null;
    final total = base * _count;
    return total > _maxAmount ? null : total;
  }

  void _changeCount({required bool up}) =>
      setState(() => _count = PortionCount.next(_count, up: up));

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _setAmount(double amount) {
    setState(() => _amountController.text = formatNumber(amount));
  }

  /// Adds to the diary, or to the plan on [planDay].
  Future<void> _save({DateTime? planDay}) async {
    final amount = _amount;
    if (amount == null || _saving) return;
    setState(() => _saving = true);
    final product = widget.product;
    final entry = DiaryEntry(
      barcode: product.barcode,
      productName: product.name ?? S.unnamedProduct,
      amount: amount,
      unit: product.unit,
      mealType: _mealType,
      date: diaryDateKey(planDay ?? ref.read(selectedDateProvider)),
      createdAt: DateTime.now(),
      per100: product.nutriments,
      stores: product.stores,
    );
    try {
      if (planDay != null) {
        await ref.read(mealPlanControllerProvider).add(entry);
        widget.onPlanned?.call(planDay);
      } else {
        await ref.read(diaryControllerProvider).add(entry);
        widget.onAdded?.call();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.genericError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _planForPickedDay() async {
    final today = dateOnly(DateTime.now());
    final day = await showDatePicker(
      context: context,
      initialDate: today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: S.planForDay,
    );
    if (day != null && mounted) await _save(planDay: day);
  }

  String _portionLabel(QuickPortion p) {
    final amount = formatAmount(p.amount, widget.product.unit);
    return switch (p.kind) {
      QuickPortionKind.hundred => amount,
      QuickPortionKind.serving => '${S.quickServing} · $amount',
      QuickPortionKind.package =>
        '${widget.product.isRecipe ? S.quickWhole : S.quickPackage} · $amount',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = MacroColors.of(context);
    final product = widget.product;
    final base = _baseAmount;
    final amount = _amount;
    final visibleMeals = ref.watch(
      currentSettingsProvider.select((s) => s.visibleMeals),
    );
    final portion = amount == null
        ? null
        : scalePortion(product.nutriments, amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in quickPortionsFor(product))
              ChoiceChip(
                label: Text(_portionLabel(p)),
                selected: base == p.amount,
                onSelected: (_) => _setAmount(p.amount),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          style: theme.textTheme.titleMedium,
          decoration: InputDecoration(
            labelText: S.amountLabel(product.unit),
            suffixText: product.unit.symbol,
            errorText: base == null
                ? S.invalidAmount
                : amount == null
                ? S.amountTooLarge(formatAmount(_maxAmount, product.unit))
                : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(S.portionCount, style: theme.textTheme.titleSmall),
            ),
            IconButton.filledTonal(
              tooltip: S.less,
              icon: const Icon(Icons.remove_rounded),
              onPressed: _count > PortionCount.min
                  ? () => _changeCount(up: false)
                  : null,
            ),
            SizedBox(
              width: 56,
              child: Text(
                '× ${formatNumber(_count)}',
                key: const ValueKey('portion-count'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton.filledTonal(
              tooltip: S.more,
              icon: const Icon(Icons.add_rounded),
              onPressed: _count < PortionCount.max
                  ? () => _changeCount(up: true)
                  : null,
            ),
          ],
        ),
        if (_count != 1 && base != null && amount != null)
          Text(
            S.totalAmount(
              formatNumber(_count),
              formatAmount(base, product.unit),
              formatAmount(amount, product.unit),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 16),
        Text(S.meal, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in MealType.values.where(
              (m) => visibleMeals.contains(m) || m == _mealType,
            ))
              ChoiceChip(
                label: Text(S.mealType(type)),
                selected: _mealType == type,
                onSelected: (_) => setState(() => _mealType = type),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (portion != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                _PortionStat(S.protein, portion.protein, colors.protein),
                _PortionStat(S.fat, portion.fat, colors.fat),
                _PortionStat(S.carbs, portion.carbs, colors.carbs),
              ],
            ),
          ),
        if (widget.planDate case final planDate?)
          FilledButton.icon(
            onPressed: amount == null || _saving
                ? null
                : () => _save(planDay: planDate),
            icon: const Icon(Icons.event_available_rounded),
            label: Text(
              S.addToPlanKcal(S.shortDate(planDate), formatKcal(portion?.kcal)),
            ),
          )
        else ...[
          FilledButton.icon(
            onPressed: amount == null || _saving ? null : _save,
            icon: const Icon(Icons.add_rounded),
            label: Text(S.addToDiaryKcal(formatKcal(portion?.kcal))),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: amount == null || _saving ? null : _planForPickedDay,
            icon: const Icon(Icons.event_rounded),
            label: const Text(S.planForDay),
          ),
        ],
      ],
    );
  }
}

class _PortionStat extends StatelessWidget {
  const _PortionStat(this.label, this.value, this.color);

  final String label;
  final double? value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label ${formatGrams(value)}',
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
