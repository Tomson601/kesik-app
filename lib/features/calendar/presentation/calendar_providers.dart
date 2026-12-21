import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../diary/domain/diary_date.dart';
import '../../training/presentation/training_providers.dart';
import '../data/calendar_repository.dart';
import '../domain/calendar_day.dart';
import '../domain/calendar_event.dart';
import '../domain/calendar_view.dart';

export '../domain/calendar_view.dart';

final calendarRepositoryProvider = FutureProvider<CalendarRepository>(
  (ref) async => CalendarRepository(await ref.watch(databaseProvider.future)),
);

class CalendarViewNotifier extends Notifier<CalendarView> {
  @override
  CalendarView build() => CalendarView.month;

  void select(CalendarView view) => state = view;
}

final calendarViewProvider =
    NotifierProvider<CalendarViewNotifier, CalendarView>(
      CalendarViewNotifier.new,
    );

/// The day the calendar is positioned on.
class CalendarFocusNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(DateTime.now());

  void select(DateTime day) => state = dateOnly(day);

  void today() => state = dateOnly(DateTime.now());
}

final calendarFocusProvider = NotifierProvider<CalendarFocusNotifier, DateTime>(
  CalendarFocusNotifier.new,
);

/// Event occurrences by date key from the first to the second day.
final calendarOccurrencesProvider = FutureProvider.autoDispose
    .family<Map<String, List<EventOccurrence>>, (DateTime, DateTime)>((
      ref,
      range,
    ) async {
      final repository = await ref.watch(calendarRepositoryProvider.future);
      final events = await repository.between(
        diaryDateKey(range.$1),
        diaryDateKey(range.$2),
      );
      return occurrencesBetween(events, range.$1, range.$2);
    });

/// Every day from the first to the second date with its events and workout.
final calendarDaysProvider = FutureProvider.autoDispose
    .family<List<CalendarDay>, (DateTime, DateTime)>((ref, range) async {
      final occurrences = await ref.watch(
        calendarOccurrencesProvider(range).future,
      );
      final plan = await ref.watch(workoutPlanProvider.future);
      final checks = await ref.watch(
        workoutChecksRangeProvider((
          diaryDateKey(range.$1),
          diaryDateKey(range.$2),
        )).future,
      );
      return buildCalendarDays(
        from: range.$1,
        to: range.$2,
        occurrences: occurrences,
        plan: plan,
        checks: checks,
      );
    });

/// All events (for reminders and export).
final allCalendarEventsProvider = FutureProvider<List<CalendarEvent>>((
  ref,
) async {
  final repository = await ref.watch(calendarRepositoryProvider.future);
  return repository.all();
});

class CalendarController {
  CalendarController(this._ref);

  final Ref _ref;

  Future<CalendarEvent> save(CalendarEvent event) async {
    final repository = await _ref.read(calendarRepositoryProvider.future);
    final saved = await repository.save(event);
    _refresh();
    return saved;
  }

  Future<void> delete(int id) async {
    final repository = await _ref.read(calendarRepositoryProvider.future);
    await repository.delete(id);
    _refresh();
  }

  void _refresh() => _ref
    ..invalidate(calendarOccurrencesProvider)
    ..invalidate(allCalendarEventsProvider);
}

final calendarControllerProvider = Provider<CalendarController>(
  CalendarController.new,
);
