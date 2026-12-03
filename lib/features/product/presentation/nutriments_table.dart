import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';

/// Energy and macros with color dots; unknown values show "brak danych".
class NutrimentsTable extends StatelessWidget {
  const NutrimentsTable({super.key, required this.nutriments});

  final Nutriments nutriments;

  @override
  Widget build(BuildContext context) {
    final colors = MacroColors.of(context);
    final rows = [
      (S.energy, formatKcal(nutriments.kcal), nutriments.kcal, colors.kcal),
      (
        S.protein,
        formatGrams(nutriments.protein),
        nutriments.protein,
        colors.protein,
      ),
      (S.fat, formatGrams(nutriments.fat), nutriments.fat, colors.fat),
      (S.carbs, formatGrams(nutriments.carbs), nutriments.carbs, colors.carbs),
    ];
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final (label, text, value, color) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: value == null ? null : FontWeight.w700,
                    fontStyle: value == null ? FontStyle.italic : null,
                    color: value == null ? theme.colorScheme.outline : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
