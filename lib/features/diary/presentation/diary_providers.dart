import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../data/diary_repository.dart';
import '../domain/diary_date.dart';
import '../domain/diary_entry.dart';

final diaryRepositoryProvider = FutureProvider<DiaryRepository>(
  (ref) async => DiaryRepository(await ref.watch(databaseProvider.future)),
);

/// The day shown in the diary (date only, local time).
class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => dateOnly(DateTime.now());

  void previous() => state = state.subtract(const Duration(days: 1));

  void next() {
    final candidate = DateTime(state.year, state.month, state.day + 1);
    if (!candidate.isAfter(dateOnly(DateTime.now()))) state = candidate;
  }

  /// Selects [date]; days after today are clamped to today.
  void select(DateTime date) {
    final today = dateOnly(DateTime.now());
    final day = dateOnly(date);
    state = day.isAfter(today) ? today : day;
  }
}

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, DateTime>(
  SelectedDateNotifier.new,
);

final diaryEntriesProvider = FutureProvider.autoDispose<List<DiaryEntry>>((
  ref,
) async {
  final date = ref.watch(selectedDateProvider);
  final repository = await ref.watch(diaryRepositoryProvider.future);
  return repository.entriesForDate(diaryDateKey(date));
});

/// Write operations on the diary; refreshes the entry list afterwards.
class DiaryController {
  DiaryController(this._ref);

  final Ref _ref;

  Future<DiaryEntry> add(DiaryEntry entry) async {
    final repository = await _ref.read(diaryRepositoryProvider.future);
    final saved = await repository.add(entry);
    _ref.invalidate(diaryEntriesProvider);
    return saved;
  }

  Future<void> delete(int id) async {
    final repository = await _ref.read(diaryRepositoryProvider.future);
    await repository.delete(id);
    _ref.invalidate(diaryEntriesProvider);
  }
}

final diaryControllerProvider = Provider<DiaryController>(DiaryController.new);
