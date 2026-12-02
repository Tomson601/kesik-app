import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/models/nutriments.dart';
import '../../../core/strings.dart';

/// Energy and macros; unknown values are shown as "brak danych".
class NutrimentsTable extends StatelessWidget {
  const NutrimentsTable({super.key, required this.nutriments});

  final Nutriments nutriments;

  @override
  Widget build(BuildContext context) {
    final rows = [
      (S.energy, formatKcal(nutriments.kcal), nutriments.kcal == null),
      (S.protein, formatGrams(nutriments.protein), nutriments.protein == null),
      (S.fat, formatGrams(nutriments.fat), nutriments.fat == null),
      (S.carbs, formatGrams(nutriments.carbs), nutriments.carbs == null),
    ];
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final (label, value, missing) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: missing ? null : FontWeight.w600,
                    fontStyle: missing ? FontStyle.italic : null,
                    color: missing ? theme.colorScheme.outline : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
