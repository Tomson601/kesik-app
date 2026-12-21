import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../diary/domain/meal_type.dart';
import '../../calendar/presentation/calendar_providers.dart';
import '../../diary/presentation/diary_providers.dart';
import '../../planner/presentation/planner_providers.dart';
import '../../stats/presentation/stats_providers.dart';
import '../../tracking/presentation/tracking_providers.dart';
import '../../training/presentation/training_providers.dart';
import '../../product/presentation/product_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../recipes/presentation/recipe_providers.dart';
import '../../search/presentation/search_providers.dart';
import '../data/data_maintenance.dart';
import '../data/settings_repository.dart';
import '../../reminders/domain/reminder_settings.dart';
import '../../tracking/domain/tracking.dart';
import '../domain/app_settings.dart';

final settingsRepositoryProvider = FutureProvider<SettingsRepository>(
  (ref) async => SettingsRepository(await ref.watch(databaseProvider.future)),
);

/// User preferences. Falls back to defaults if they cannot be read, so a
/// storage problem never blocks the app.
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    try {
      final repository = await ref.watch(settingsRepositoryProvider.future);
      return await repository.load();
    } catch (e) {
      debugPrint('Settings unavailable: $e');
      return AppSettings.defaults;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) =>
      _update((s) => s.copyWith(themeMode: mode));

  Future<void> setMealVisible(MealType meal, {required bool visible}) =>
      _update((s) => s.withMealVisible(meal, visible: visible));

  Future<void> setReminders(ReminderSettings reminders) =>
      _update((s) => s.copyWith(reminders: reminders));

  Future<void> setHydration(HydrationSettings hydration) =>
      _update((s) => s.copyWith(hydration: hydration));

  /// Applies the change at once, then saves it.
  Future<void> _update(AppSettings Function(AppSettings) change) async {
    final current = state.value ?? AppSettings.defaults;
    final next = change(current);
    if (next == current) return;
    state = AsyncData(next);
    final repository = await ref.read(settingsRepositoryProvider.future);
    await repository.save(next);
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

/// Settings for widgets: defaults while loading.
final currentSettingsProvider = Provider<AppSettings>(
  (ref) => ref.watch(settingsProvider).value ?? AppSettings.defaults,
);

/// "Dane" section: clearing the cache and deleting all data.
class DataController {
  DataController(this._ref);

  final Ref _ref;

  Future<int> clearCache() async {
    final removed = await clearProductCache(
      await _ref.read(databaseProvider.future),
    );
    _ref.invalidate(productSearchProvider);
    return removed;
  }

  Future<void> deleteAll() async {
    await deleteAllData(await _ref.read(databaseProvider.future));
    refreshUserData(_ref);
  }
}

/// Reloads everything read from user tables, after deleting or restoring
/// all data.
void refreshUserData(Ref ref) => ref
  ..invalidate(diaryEntriesProvider)
  ..invalidate(userProductsProvider)
  ..invalidate(recipesProvider)
  ..invalidate(productSearchProvider)
  ..invalidate(mealPlanRangeProvider)
  ..invalidate(mealPlanDayProvider)
  ..invalidate(weightEntriesProvider)
  ..invalidate(latestWeightProvider)
  ..invalidate(statsProvider)
  ..invalidate(streakProvider)
  ..invalidate(calendarOccurrencesProvider)
  ..invalidate(allCalendarEventsProvider)
  ..invalidate(dayTrackingProvider)
  ..invalidate(trackingRangeProvider)
  ..invalidate(workoutPlanProvider)
  ..invalidate(workoutChecksProvider)
  ..invalidate(workoutChecksRangeProvider)
  ..invalidate(settingsProvider)
  // Last: with no profile the app shows the onboarding again.
  ..invalidate(profileProvider);

final dataControllerProvider = Provider<DataController>(DataController.new);
