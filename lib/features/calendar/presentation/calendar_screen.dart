import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../diary/domain/diary_date.dart';
import '../../planner/domain/month_grid.dart';
import '../domain/calendar_day.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';
import 'event_colors.dart';
import 'event_details.dart';
import 'event_editor_screen.dart';

/// Days shown by [view] around [focus].
(DateTime, DateTime) visibleRange(CalendarView view, DateTime focus) {
  final f = dateOnly(focus);
  return switch (view) {
    CalendarView.month => (monthGrid(f).first, monthGrid(f).last),
    CalendarView.week => (
      DateTime(f.year, f.month, f.day - (f.weekday - 1)),
      DateTime(f.year, f.month, f.day - (f.weekday - 1) + 6),
    ),
    CalendarView.threeDays => (f, DateTime(f.year, f.month, f.day + 2)),
    CalendarView.day => (f, f),
    CalendarView.schedule => (f, DateTime(f.year, f.month, f.day + 90)),
  };
}

/// The focus after swiping one page forward (or back with [step] -1).
DateTime shiftFocus(CalendarView view, DateTime focus, int step) =>
    switch (view) {
      CalendarView.month => DateTime(focus.year, focus.month + step),
      CalendarView.week => DateTime(
        focus.year,
        focus.month,
        focus.day + 7 * step,
      ),
      CalendarView.threeDays => DateTime(
        focus.year,
        focus.month,
        focus.day + 3 * step,
      ),
      CalendarView.day || CalendarView.schedule => DateTime(
        focus.year,
        focus.month,
        focus.day + step,
      ),
    };

/// Opens the editor for a new event on [day], optionally at [startMinute].
Future<void> createEvent(
  BuildContext context, {
  required DateTime day,
  int? startMinute,
}) => Navigator.of(context).push(
  EventEditorScreen.route(
    CalendarEvent(
      title: '',
      date: diaryDateKey(day),
      startMinute: startMinute ?? _nextFullHour(day),
      endMinute: (startMinute ?? _nextFullHour(day)) + 60,
    ),
  ),
);

int _nextFullHour(DateTime day) {
  final now = DateTime.now();
  if (dateOnly(now) != dateOnly(day)) return 9 * 60;
  return math.min((now.hour + 1) * 60, 23 * 60);
}

/// "Kalendarz": the user's events and planned workouts in Google Calendar
/// style layouts.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(calendarViewProvider);
    final focus = ref.watch(calendarFocusProvider);
    final focusNotifier = ref.read(calendarFocusProvider.notifier);
    final today = dateOnly(DateTime.now());

    void swipe(DragEndDetails d) {
      final v = d.primaryVelocity ?? 0;
      if (v.abs() < 250 || view == CalendarView.schedule) return;
      focusNotifier.select(shiftFocus(view, focus, v < 0 ? 1 : -1));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(S.monthTitle(focus)),
        actions: [
          if (view != CalendarView.schedule) ...[
            IconButton(
              tooltip: S.previousPeriod,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () =>
                  focusNotifier.select(shiftFocus(view, focus, -1)),
            ),
            IconButton(
              tooltip: S.nextPeriod,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => focusNotifier.select(shiftFocus(view, focus, 1)),
            ),
          ],
          IconButton(
            tooltip: S.goToToday,
            onPressed: focusNotifier.today,
            icon: _TodayIcon(day: today.day),
          ),
          PopupMenuButton<CalendarView>(
            tooltip: S.calendarViewMenu,
            icon: Icon(_viewIcon(view)),
            initialValue: view,
            onSelected: ref.read(calendarViewProvider.notifier).select,
            itemBuilder: (context) => [
              for (final v in CalendarView.values)
                PopupMenuItem(
                  value: v,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(_viewIcon(v)),
                    title: Text(S.calendarViewName(v)),
                  ),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'new-event',
        tooltip: S.newEvent,
        onPressed: () => createEvent(context, day: focus),
        child: const Icon(Icons.add_rounded),
      ),
      body: GestureDetector(
        onHorizontalDragEnd: swipe,
        behavior: HitTestBehavior.translucent,
        child: _CalendarBody(view: view, focus: focus, today: today),
      ),
    );
  }

  static IconData _viewIcon(CalendarView view) => switch (view) {
    CalendarView.schedule => Icons.view_agenda_outlined,
    CalendarView.day => Icons.view_day_outlined,
    CalendarView.threeDays => Icons.view_column_outlined,
    CalendarView.week => Icons.view_week_outlined,
    CalendarView.month => Icons.calendar_view_month_outlined,
  };
}

class _TodayIcon extends StatelessWidget {
  const _TodayIcon({required this.day});

  final int day;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color;
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: color ?? Colors.grey, width: 1.6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$day',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _CalendarBody extends ConsumerWidget {
  const _CalendarBody({
    required this.view,
    required this.focus,
    required this.today,
  });

  final CalendarView view;
  final DateTime focus;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = visibleRange(view, focus);
    final days = ref.watch(calendarDaysProvider(range));
    return switch (days) {
      AsyncData(:final value) => switch (view) {
        CalendarView.month => MonthView(
          month: focus,
          days: value,
          today: today,
          onOpenDay: (day) {
            ref.read(calendarFocusProvider.notifier).select(day);
            ref.read(calendarViewProvider.notifier).select(CalendarView.day);
          },
        ),
        CalendarView.schedule => ScheduleView(days: value, today: today),
        _ => TimelineView(days: value, today: today),
      },
      AsyncError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(S.calendarLoadError),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.invalidate(calendarDaysProvider(range)),
              child: const Text(S.retry),
            ),
          ],
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

// ---------------------------------------------------------------------------
// Month

/// Month grid with coloured event chips, Monday first.
class MonthView extends StatelessWidget {
  const MonthView({
    super.key,
    required this.month,
    required this.days,
    required this.today,
    required this.onOpenDay,
  });

  final DateTime month;
  final List<CalendarDay> days;
  final DateTime today;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weeks = days.length ~/ 7;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              for (final label in S.weekdaysShort)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            children: [
              for (var w = 0; w < weeks; w++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: _MonthCell(
                            data: days[w * 7 + i],
                            inMonth: days[w * 7 + i].day.month == month.month,
                            isToday: days[w * 7 + i].day == today,
                            onTap: () => onOpenDay(days[w * 7 + i].day),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.data,
    required this.inMonth,
    required this.isToday,
    required this.onTap,
  });

  final CalendarDay data;
  final bool inMonth;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outlineVariant, width: 0.5),
            left: BorderSide(color: scheme.outlineVariant, width: 0.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(2, 3, 2, 2),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const chipHeight = 17.0;
            final room = ((constraints.maxHeight - 26) / chipHeight).floor();
            final chips = <Widget>[
              if (data.workout case final workout?)
                _MonthChip(
                  label: workout.name,
                  color: scheme.secondaryContainer,
                  textColor: scheme.onSecondaryContainer,
                  icon: data.progress?.complete == true
                      ? Icons.check_rounded
                      : Icons.fitness_center_rounded,
                ),
              for (final e in data.events)
                e.allDay
                    ? _MonthChip(
                        label: e.title,
                        color: eventColor(e.color),
                        textColor: onEventColor(eventColor(e.color)),
                      )
                    : _MonthTimedChip(event: e),
            ];
            final shown = room <= 0
                ? 0
                : chips.length > room
                ? room - 1
                : chips.length;
            final hidden = chips.length - shown;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: isToday
                        ? BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          )
                        : null,
                    child: Text(
                      '${data.day.day}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: isToday ? FontWeight.w700 : null,
                        color: isToday
                            ? scheme.onPrimary
                            : inMonth
                            ? scheme.onSurface
                            : scheme.outline,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                ...chips.take(shown),
                if (hidden > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      S.moreEvents(hidden),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({
    required this.label,
    required this.color,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color color;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    height: 15,
    margin: const EdgeInsets.only(bottom: 2),
    padding: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 10, color: textColor),
          const SizedBox(width: 2),
        ],
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 10,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Timed events in the month: a dot in the event colour and the title.
class _MonthTimedChip extends StatelessWidget {
  const _MonthTimedChip({required this.event});

  final CalendarEvent event;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 15,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: eventColor(event.color),
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Text(
                event.title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.clip,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.3,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Day / 3 days / week

const _hourHeight = 56.0;
const _gutter = 48.0;

/// Hours of one or more days with events placed by time; all-day events
/// and workouts on top. Tap an empty hour to add an event there.
class TimelineView extends StatefulWidget {
  const TimelineView({super.key, required this.days, required this.today});

  final List<CalendarDay> days;
  final DateTime today;

  @override
  State<TimelineView> createState() => _TimelineViewState();
}

class _TimelineViewState extends State<TimelineView> {
  late final ScrollController _scroll;
  Timer? _clock;
  var _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    final hour = math.max(0, _now.hour - 1).clamp(0, 16);
    _scroll = ScrollController(initialScrollOffset: hour * _hourHeight);
    _clock = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _clock?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = widget.days;
    final hasAllDay = days.any(
      (d) => d.workout != null || d.allDayEvents.isNotEmpty,
    );

    return Column(
      children: [
        // Day headers.
        Row(
          children: [
            const SizedBox(width: _gutter),
            for (final d in days)
              Expanded(
                child: _DayHeader(day: d.day, isToday: d.day == widget.today),
              ),
          ],
        ),
        if (hasAllDay)
          Container(
            padding: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
            ),
            constraints: const BoxConstraints(maxHeight: 96),
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: _gutter),
                  for (final d in days)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Column(
                          children: [
                            if (d.workout != null) WorkoutChip(day: d),
                            for (final e in d.allDayEvents)
                              EventChip(event: e, day: d.day),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        else
          Divider(height: 1, color: scheme.outlineVariant),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              height: 24 * _hourHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: _gutter,
                    child: Stack(
                      children: [
                        for (var h = 1; h < 24; h++)
                          Positioned(
                            top: h * _hourHeight - 7,
                            right: 8,
                            child: Text(
                              '$h:00',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  for (final d in days)
                    Expanded(
                      child: _DayColumn(
                        data: d,
                        nowMinute: d.day == dateOnly(_now)
                            ? _now.hour * 60 + _now.minute
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.isToday});

  final DateTime day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Text(
            S.weekdaysShort[day.weekday - 1],
            style: theme.textTheme.labelSmall?.copyWith(
              color: isToday ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: isToday
                ? BoxDecoration(color: scheme.primary, shape: BoxShape.circle)
                : null,
            child: Text(
              '${day.day}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: isToday ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({required this.data, required this.nowMinute});

  final CalendarDay data;
  final int? nowMinute;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final slots = layoutDay(data.events);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final hour = (details.localPosition.dy / _hourHeight).floor().clamp(
              0,
              23,
            );
            createEvent(context, day: data.day, startMinute: hour * 60);
          },
          child: Stack(
            children: [
              // Hour lines and the column border.
              for (var h = 0; h < 24; h++)
                Positioned(
                  top: h * _hourHeight,
                  left: 0,
                  right: 0,
                  child: Divider(height: 1, color: scheme.outlineVariant),
                ),
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                child: VerticalDivider(width: 1, color: scheme.outlineVariant),
              ),
              for (final slot in slots)
                Positioned(
                  top: slot.event.start / 60 * _hourHeight + 1,
                  height: math.max(
                    (slot.event.end - slot.event.start) / 60 * _hourHeight - 2,
                    18,
                  ),
                  left: 2 + slot.column * (width - 4) / slot.columns,
                  width: (width - 4) / slot.columns - 2,
                  child: _TimelineEvent(event: slot.event, day: data.day),
                ),
              if (nowMinute case final minute?)
                Positioned(
                  top: minute / 60 * _hourHeight - 5,
                  left: -5,
                  right: 0,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: scheme.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Container(height: 2, color: scheme.error),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({required this.event, required this.day});

  final CalendarEvent event;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final color = eventColor(event.color);
    final fg = onEventColor(color);
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showEventDetails(context, event, day),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
          child: LayoutBuilder(
            builder: (context, c) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title.isEmpty ? S.untitled : event.title,
                  maxLines: c.maxHeight > 40 ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (c.maxHeight > 30)
                  Text(
                    S.timeRange(event.start, event.end),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(fontSize: 11, color: fg),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An all-day event as a coloured bar; tap for details.
class EventChip extends StatelessWidget {
  const EventChip({super.key, required this.event, required this.day});

  final CalendarEvent event;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final color = eventColor(event.color);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showEventDetails(context, event, day),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              event.title.isEmpty ? S.untitled : event.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: onEventColor(color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The planned workout as an all-day bar; tap to tick exercises.
class WorkoutChip extends StatelessWidget {
  const WorkoutChip({super.key, required this.day});

  final CalendarDay day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final workout = day.workout!;
    final progress = day.progress;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showWorkoutSheet(context, day.day),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Icon(
                  progress?.complete == true
                      ? Icons.check_circle_rounded
                      : Icons.fitness_center_rounded,
                  size: 13,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    progress == null || progress.total == 0
                        ? workout.name
                        : '${workout.name} ${progress.done}/${progress.total}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Schedule

/// Upcoming days that have something, grouped by month.
class ScheduleView extends StatelessWidget {
  const ScheduleView({super.key, required this.days, required this.today});

  final List<CalendarDay> days;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = days.where((d) => !d.isEmpty).toList();
    if (busy.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            S.scheduleEmpty,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    final items = <Widget>[];
    int? month;
    for (final d in busy) {
      if (d.day.month != month) {
        month = d.day.month;
        items.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              S.monthTitle(d.day),
              style: theme.textTheme.titleMedium,
            ),
          ),
        );
      }
      items.add(_ScheduleDay(data: d, isToday: d.day == today));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: items,
    );
  }
}

class _ScheduleDay extends StatelessWidget {
  const _ScheduleDay({required this.data, required this.isToday});

  final CalendarDay data;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: _DayHeader(day: data.day, isToday: isToday),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data.workout case final workout?)
                    _ScheduleCard(
                      title: workout.name,
                      subtitle: data.progress == null
                          ? null
                          : S.exercisesDone(
                              data.progress!.done,
                              data.progress!.total,
                            ),
                      color: scheme.secondaryContainer,
                      textColor: scheme.onSecondaryContainer,
                      icon: data.progress?.complete == true
                          ? Icons.check_circle_rounded
                          : Icons.fitness_center_rounded,
                      onTap: () => showWorkoutSheet(context, data.day),
                    ),
                  for (final e in data.events)
                    _ScheduleCard(
                      title: e.title.isEmpty ? S.untitled : e.title,
                      subtitle: e.allDay
                          ? S.allDay
                          : S.timeRange(e.start, e.end),
                      color: eventColor(e.color),
                      textColor: onEventColor(eventColor(e.color)),
                      onTap: () => showEventDetails(context, e, data.day),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.title,
    required this.color,
    required this.textColor,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final Color color;
  final Color textColor;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: textColor),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(fontSize: 12, color: textColor),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
