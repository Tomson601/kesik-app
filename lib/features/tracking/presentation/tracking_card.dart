import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../settings/presentation/settings_providers.dart';
import '../domain/tracking.dart';
import 'tracking_providers.dart';

/// Water of the day with "+ glass" / undo, and creatine to tick off.
class TrackingCard extends ConsumerWidget {
  const TrackingCard({super.key, required this.date});

  /// `yyyy-MM-dd`.
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = ref.watch(currentSettingsProvider);
    final hydration = settings.hydration;
    final tracked =
        ref.watch(dayTrackingProvider(date)).value ?? DayTracking.empty;
    final controller = ref.read(trackingControllerProvider);
    final progress = (tracked.waterMl / hydration.goalMl).clamp(0.0, 1.0);
    final creatine = tracked.took(Supplement.creatine);
    final showCreatine = settings.reminders.creatine || creatine;
    const water = Color(0xFF29A3E0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: water.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.water_drop_rounded, color: water),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.water, style: theme.textTheme.titleMedium),
                      Text(
                        S.waterOfGoal(tracked.waterMl, hydration.goalMl),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: S.waterUndo,
                  icon: const Icon(Icons.remove_rounded),
                  onPressed: tracked.waterMl == 0
                      ? null
                      : () => controller.undoWater(date),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('${hydration.glassMl} ml'),
                  onPressed: () => controller.addWater(date, hydration.glassMl),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: water,
                  backgroundColor: water.withValues(alpha: 0.15),
                ),
              ),
            ),
            if (showCreatine) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  avatar: creatine
                      ? null
                      : const Icon(Icons.medication_outlined),
                  label: const Text(S.creatine),
                  selected: creatine,
                  onSelected: (on) =>
                      controller.setTaken(date, Supplement.creatine, on),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
