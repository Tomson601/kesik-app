import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../settings/presentation/settings_providers.dart';
import '../domain/reminder_settings.dart';
import 'reminder_providers.dart';

/// "Powiadomienia": which reminders to show and when.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  /// Saves [next]. Turning a reminder on asks for the notification
  /// permission first; without it the switch stays off.
  Future<void> _set(
    BuildContext context,
    WidgetRef ref,
    ReminderSettings current,
    ReminderSettings next,
  ) async {
    final enabling =
        (next.meals && !current.meals) ||
        (next.planTomorrow && !current.planTomorrow) ||
        (next.weighIn && !current.weighIn);
    if (enabling) {
      final messenger = ScaffoldMessenger.of(context);
      final granted = await ref
          .read(reminderServiceProvider)
          .requestPermission()
          .catchError((Object _) => false);
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(content: Text(S.notificationsDenied)),
        );
        return;
      }
    }
    await ref.read(settingsProvider.notifier).setReminders(next);
  }

  Future<int?> _pickTime(BuildContext context, int minutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentSettingsProvider);
    final r = settings.reminders;
    final theme = Theme.of(context);

    Future<void> set(ReminderSettings next) => _set(context, ref, r, next);

    Widget timeTile(
      String title,
      int minutes,
      ReminderSettings Function(int) apply, {
      bool enabled = true,
    }) => ListTile(
      enabled: enabled,
      contentPadding: const EdgeInsets.only(left: 32, right: 16),
      title: Text(title),
      trailing: Text(
        S.clockTime(minutes),
        style: theme.textTheme.titleMedium?.copyWith(
          color: enabled ? theme.colorScheme.primary : null,
        ),
      ),
      onTap: () async {
        final picked = await _pickTime(context, minutes);
        if (picked != null) await set(apply(picked));
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text(S.reminders)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.restaurant_outlined),
                  title: const Text(S.mealReminders),
                  subtitle: const Text(S.mealRemindersHint),
                  value: r.meals,
                  onChanged: (on) => set(r.copyWith(meals: on)),
                ),
                for (final meal in settings.visibleMeals)
                  timeTile(
                    S.mealType(meal),
                    r.mealTime(meal),
                    (m) => r.withMealTime(meal, m),
                    enabled: r.meals,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.calendar_month_outlined),
                  title: const Text(S.planReminder),
                  subtitle: const Text(S.planReminderHint),
                  value: r.planTomorrow,
                  onChanged: (on) => set(r.copyWith(planTomorrow: on)),
                ),
                timeTile(
                  S.reminderTime,
                  r.planTime,
                  (m) => r.copyWith(planTime: m),
                  enabled: r.planTomorrow,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.monitor_weight_outlined),
                  title: const Text(S.weighInReminder),
                  value: r.weighIn,
                  onChanged: (on) => set(r.copyWith(weighIn: on)),
                ),
                ListTile(
                  enabled: r.weighIn,
                  contentPadding: const EdgeInsets.only(left: 32, right: 16),
                  title: const Text(S.weighInDay),
                  trailing: DropdownButton<int>(
                    value: r.weighInWeekday,
                    underline: const SizedBox.shrink(),
                    onChanged: r.weighIn
                        ? (d) => set(r.copyWith(weighInWeekday: d))
                        : null,
                    items: [
                      for (var d = DateTime.monday; d <= DateTime.sunday; d++)
                        DropdownMenuItem(
                          value: d,
                          child: Text(S.weekdayName(d)),
                        ),
                    ],
                  ),
                ),
                timeTile(
                  S.reminderTime,
                  r.weighInTime,
                  (m) => r.copyWith(weighInTime: m),
                  enabled: r.weighIn,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              S.remindersNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
