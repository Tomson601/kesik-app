import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../data/tracking_repository.dart';
import '../domain/tracking.dart';

final trackingRepositoryProvider = FutureProvider<TrackingRepository>(
  (ref) async => TrackingRepository(await ref.watch(databaseProvider.future)),
);

/// Water and supplements of one day (`yyyy-MM-dd`).
final dayTrackingProvider = FutureProvider.autoDispose
    .family<DayTracking, String>((ref, date) async {
      final repository = await ref.watch(trackingRepositoryProvider.future);
      return repository.forDate(date);
    });

/// Days with water or supplements from the first to the second date.
final trackingRangeProvider = FutureProvider.autoDispose
    .family<Map<String, DayTracking>, (String, String)>((ref, range) async {
      final repository = await ref.watch(trackingRepositoryProvider.future);
      return repository.between(range.$1, range.$2);
    });

class TrackingController {
  TrackingController(this._ref);

  final Ref _ref;

  Future<void> addWater(String date, int ml) async {
    await (await _repository()).addWater(date, ml);
    refresh();
  }

  /// Removes the last glass of [date]; false when there was none.
  Future<bool> undoWater(String date) async {
    final removed = await (await _repository()).undoWater(date);
    refresh();
    return removed;
  }

  Future<void> setTaken(String date, Supplement s, bool taken) async {
    await (await _repository()).setTaken(date, s, taken);
    refresh();
  }

  /// Reloads after a change, also one made from a notification.
  void refresh() => _ref
    ..invalidate(dayTrackingProvider)
    ..invalidate(trackingRangeProvider);

  Future<TrackingRepository> _repository() =>
      _ref.read(trackingRepositoryProvider.future);
}

final trackingControllerProvider = Provider<TrackingController>(
  TrackingController.new,
);
