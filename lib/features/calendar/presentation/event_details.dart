import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../training/presentation/workout_checklist.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';
import 'event_colors.dart';
import 'event_editor_screen.dart';

/// Bottom sheet with an event occurrence on [day]: edit and delete.
Future<void> showEventDetails(
  BuildContext context,
  CalendarEvent event,
  DateTime day,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _EventDetails(event: event, day: day),
);

/// Bottom sheet with the workout planned on [day] to tick off.
Future<void> showWorkoutSheet(BuildContext context, DateTime day) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        builder: (context, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: WorkoutChecklist(date: day),
        ),
      ),
    );

class _EventDetails extends ConsumerWidget {
  const _EventDetails({required this.event, required this.day});

  final CalendarEvent event;
  final DateTime day;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(S.deleteEventTitle),
        content: Text(
          event.repeat == EventRepeat.none
              ? S.deleteEventBody
              : S.deleteRepeatingEventBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(S.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(calendarControllerProvider).delete(event.id!);
    navigator.pop();
    messenger.showSnackBar(const SnackBar(content: Text(S.eventDeleted)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Spacer(),
                IconButton(
                  tooltip: S.edit,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.of(context)
                      ..pop()
                      ..push(EventEditorScreen.route(event));
                  },
                ),
                IconButton(
                  tooltip: S.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, ref),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      color: eventColor(event.color),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title.isEmpty ? S.untitled : event.title,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.allDay
                              ? S.longDate(day)
                              : '${S.longDate(day)} · '
                                    '${S.timeRange(event.start, event.end)}',
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (event.repeat != EventRepeat.none)
              row(Icons.repeat_rounded, S.repeatName(event.repeat)),
            if (event.remindBefore case final before?)
              row(
                Icons.notifications_outlined,
                S.reminderBeforeName(before, allDay: event.allDay),
              ),
            if (event.notes case final notes? when notes.trim().isNotEmpty)
              row(Icons.notes_rounded, notes),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
