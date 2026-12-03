import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../domain/diary_date.dart';
import 'diary_providers.dart';

/// Monday–Sunday of the selected week; tap a day to open it.
class WeekStrip extends ConsumerWidget {
  const WeekStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDateProvider);
    final notifier = ref.read(selectedDateProvider.notifier);
    final today = dateOnly(DateTime.now());
    final monday = DateTime(
      selected.year,
      selected.month,
      selected.day - (selected.weekday - 1),
    );
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);

    return Row(
      children: [
        IconButton(
          tooltip: S.previousWeek,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => notifier.select(
            DateTime(selected.year, selected.month, selected.day - 7),
          ),
        ),
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _Day(
              date: DateTime(monday.year, monday.month, monday.day + i),
              label: S.weekdaysShort[i],
              selected: selected,
              today: today,
              onTap: notifier.select,
            ),
          ),
        IconButton(
          tooltip: S.nextWeek,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: nextMonday.isAfter(today)
              ? null
              : () => notifier.select(
                  DateTime(selected.year, selected.month, selected.day + 7),
                ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.label,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final String label;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSelected = date == selected;
    final isToday = date == today;
    final isFuture = date.isAfter(today);
    final fg = isSelected
        ? scheme.onPrimary
        : isFuture
        ? scheme.outlineVariant
        : scheme.onSurface;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: isFuture ? null : () => onTap(date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: isToday && !isSelected
              ? Border.all(color: scheme.primary, width: 1.5)
              : null,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isSelected ? fg : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: theme.textTheme.titleSmall?.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }
}
