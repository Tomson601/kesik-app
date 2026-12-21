import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../../reminders/presentation/reminder_providers.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';
import 'event_colors.dart';

/// Reminder choices for timed events (minutes before the start).
const timedReminderChoices = [0, 10, 30, 60, 24 * 60];

/// Reminder choices for all-day events (minutes before 9:00 that day).
const allDayReminderChoices = [0, 24 * 60, 7 * 24 * 60];

/// Full-screen editor for a new or existing calendar event.
class EventEditorScreen extends ConsumerStatefulWidget {
  const EventEditorScreen({super.key, required this.initial});

  final CalendarEvent initial;

  static Route<void> route(CalendarEvent event) => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => EventEditorScreen(initial: event),
  );

  @override
  ConsumerState<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends ConsumerState<EventEditorScreen> {
  late CalendarEvent _event = widget.initial;
  late final _title = TextEditingController(text: widget.initial.title);
  late final _notes = TextEditingController(text: widget.initial.notes);

  /// Last times, restored when "all day" is switched off again.
  late int _lastStart = widget.initial.startMinute ?? 9 * 60;
  late int _lastEnd = widget.initial.allDay
      ? _lastStart + 60
      : widget.initial.end;
  var _saving = false;

  bool get _isNew => widget.initial.id == null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.eventTitleRequired)));
      return;
    }
    final notes = _notes.text.trim();
    final event = _event.copyWith(
      title: title,
      notes: notes.isEmpty ? null : notes,
      clearNotes: notes.isEmpty,
    );
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (event.remindBefore != null) {
      // Asked for when a reminder is first set, not at start.
      final granted = await ref
          .read(reminderServiceProvider)
          .requestPermission()
          .catchError((Object _) => false);
      if (!granted) {
        messenger.showSnackBar(
          const SnackBar(content: Text(S.notificationsDenied)),
        );
      }
    }
    setState(() => _saving = true);
    try {
      await ref.read(calendarControllerProvider).save(event);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(_isNew ? S.eventSaved : S.eventUpdated)),
      );
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text(S.genericError)));
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _event.firstDay,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _event = _event.copyWith(date: diaryDateKey(picked)));
    }
  }

  Future<int?> _pickTime(int minutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (minutes ~/ 60).clamp(0, 23),
        minute: minutes % 60,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return picked == null ? null : picked.hour * 60 + picked.minute;
  }

  Future<void> _pickStart() async {
    final picked = await _pickTime(_event.start);
    if (picked == null) return;
    // Keeps the duration, like Google Calendar.
    final duration = _event.end - _event.start;
    final end = (picked + duration).clamp(picked + 15, minutesPerDay);
    setState(() {
      _lastStart = picked;
      _lastEnd = end;
      _event = _event.copyWith(startMinute: picked, endMinute: end);
    });
  }

  Future<void> _pickEnd() async {
    final picked = await _pickTime(_event.end % minutesPerDay);
    if (picked == null) return;
    // 0:00 as the end means midnight at the end of the day.
    final end = picked == 0 ? minutesPerDay : picked;
    if (end <= _event.start) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text(S.eventEndBeforeStart)));
      }
      return;
    }
    setState(() {
      _lastEnd = end;
      _event = _event.copyWith(endMinute: end);
    });
  }

  void _setAllDay(bool allDay) {
    setState(() {
      final reminder = _event.remindBefore;
      final choices = allDay ? allDayReminderChoices : timedReminderChoices;
      _event = allDay
          ? _event.copyWith(clearTime: true)
          : _event.copyWith(startMinute: _lastStart, endMinute: _lastEnd);
      if (reminder != null && !choices.contains(reminder)) {
        _event = _event.copyWith(remindBefore: choices.first);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = _event;
    final reminderChoices = e.allDay
        ? allDayReminderChoices
        : timedReminderChoices;
    const indent = EdgeInsets.only(left: 56, right: 16);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: S.cancel,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text(S.save),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
            child: TextField(
              controller: _title,
              autofocus: _isNew,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.headlineSmall,
              decoration: const InputDecoration(
                hintText: S.eventTitleHint,
                border: InputBorder.none,
                filled: false,
              ),
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.schedule_rounded),
            title: const Text(S.allDay),
            value: e.allDay,
            onChanged: _setAllDay,
          ),
          ListTile(
            contentPadding: indent,
            title: Text(S.longDate(e.firstDay)),
            onTap: _pickDate,
          ),
          if (!e.allDay) ...[
            ListTile(
              contentPadding: indent,
              title: const Text(S.eventStart),
              trailing: Text(
                S.clockTime(e.start),
                style: theme.textTheme.titleMedium,
              ),
              onTap: _pickStart,
            ),
            ListTile(
              contentPadding: indent,
              title: const Text(S.eventEnd),
              trailing: Text(
                S.clockTime(e.end % minutesPerDay),
                style: theme.textTheme.titleMedium,
              ),
              onTap: _pickEnd,
            ),
          ],
          const Divider(),
          ListTile(
            leading: const Icon(Icons.repeat_rounded),
            title: DropdownButton<EventRepeat>(
              value: e.repeat,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              onChanged: (r) => setState(() => _event = e.copyWith(repeat: r)),
              items: [
                for (final r in EventRepeat.values)
                  DropdownMenuItem(value: r, child: Text(S.repeatName(r))),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: DropdownButton<int?>(
              value: e.remindBefore,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              onChanged: (m) => setState(
                () => _event = m == null
                    ? e.copyWith(clearReminder: true)
                    : e.copyWith(remindBefore: m),
              ),
              items: [
                const DropdownMenuItem<int?>(child: Text(S.noReminder)),
                for (final m in reminderChoices)
                  DropdownMenuItem<int?>(
                    value: m,
                    child: Text(S.reminderBeforeName(m, allDay: e.allDay)),
                  ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.circle, color: eventColor(e.color)),
            title: Text(eventColorName(e.color)),
          ),
          Padding(
            padding: indent,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < eventColors.length; i++)
                  Semantics(
                    label: eventColorName(i),
                    selected: e.color == i,
                    button: true,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () =>
                          setState(() => _event = e.copyWith(color: i)),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: eventColors[i],
                          shape: BoxShape.circle,
                        ),
                        child: e.color == i
                            ? Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: onEventColor(eventColors[i]),
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: TextField(
              controller: _notes,
              minLines: 2,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.notes_rounded),
                hintText: S.eventNotesHint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
