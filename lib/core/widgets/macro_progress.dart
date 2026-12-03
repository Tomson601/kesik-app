import 'package:material_ui/material_ui.dart';

import '../format.dart';

/// Label, amount (optionally "x / goal g") and a thin progress bar.
class MacroProgress extends StatelessWidget {
  const MacroProgress({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.goal,
  });

  final String label;
  final double? value;
  final double? goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goal = this.goal;
    final value = this.value;
    final progress = (goal != null && goal > 0 && value != null)
        ? (value / goal).clamp(0.0, 1.0)
        : 0.0;
    final amount = goal != null && value != null
        ? '${formatInteger(value)} / ${formatInteger(goal)} g'
        : formatGrams(value?.roundToDouble());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(amount, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: goal == null ? 1 : progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              color: goal == null ? color.withValues(alpha: 0.85) : color,
              backgroundColor: color.withValues(alpha: 0.15),
            ),
          ),
        ),
      ],
    );
  }
}
