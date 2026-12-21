import '../../diary/domain/meal_type.dart';
import '../../reminders/domain/reminder_settings.dart';
import '../../tracking/domain/tracking.dart';

/// Light / dark appearance; [system] follows the phone setting.
enum AppThemeMode {
  system,
  light,
  dark;

  static AppThemeMode fromName(String? name) =>
      values.firstWhere((m) => m.name == name, orElse: () => system);
}

/// User preferences stored in `app_settings`.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.hiddenMeals = const {},
    this.reminders = ReminderSettings.defaults,
    this.hydration = HydrationSettings.defaults,
  });

  static const defaults = AppSettings();

  final AppThemeMode themeMode;

  /// Meals not shown in the diary (when they have no entries).
  final Set<MealType> hiddenMeals;

  /// Notification preferences.
  final ReminderSettings reminders;

  /// Daily water goal and glass size.
  final HydrationSettings hydration;

  /// Meals in display order. Never empty.
  List<MealType> get visibleMeals {
    final visible = MealType.values.where((m) => !hiddenMeals.contains(m));
    return visible.isEmpty ? MealType.values : visible.toList();
  }

  /// [meal] shown or hidden; the last visible meal cannot be hidden.
  AppSettings withMealVisible(MealType meal, {required bool visible}) {
    final hidden = {...hiddenMeals};
    if (visible) {
      hidden.remove(meal);
    } else {
      hidden.add(meal);
      if (hidden.length >= MealType.values.length) return this;
    }
    return copyWith(hiddenMeals: hidden);
  }

  /// [suggested] if visible, otherwise the first visible meal.
  MealType visibleOr(MealType suggested) =>
      visibleMeals.contains(suggested) ? suggested : visibleMeals.first;

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    themeMode: AppThemeMode.fromName(json['themeMode'] as String?),
    hiddenMeals: {
      for (final name in json['hiddenMeals'] as List? ?? const [])
        if (MealType.values.any((m) => m.name == name))
          MealType.fromDbValue(name as String),
    },
    reminders: json['reminders'] is Map
        ? ReminderSettings.fromJson(
            (json['reminders'] as Map).cast<String, dynamic>(),
          )
        : ReminderSettings.defaults,
    hydration: json['hydration'] is Map
        ? HydrationSettings.fromJson(
            (json['hydration'] as Map).cast<String, dynamic>(),
          )
        : HydrationSettings.defaults,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'hiddenMeals': [
      for (final m in MealType.values)
        if (hiddenMeals.contains(m)) m.name,
    ],
    'reminders': reminders.toJson(),
    'hydration': hydration.toJson(),
  };

  AppSettings copyWith({
    AppThemeMode? themeMode,
    Set<MealType>? hiddenMeals,
    ReminderSettings? reminders,
    HydrationSettings? hydration,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    hiddenMeals: hiddenMeals ?? this.hiddenMeals,
    reminders: reminders ?? this.reminders,
    hydration: hydration ?? this.hydration,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.hiddenMeals.length == hiddenMeals.length &&
      other.hiddenMeals.containsAll(hiddenMeals) &&
      other.reminders == reminders &&
      other.hydration == hydration;

  @override
  int get hashCode => Object.hash(
    themeMode,
    Object.hashAllUnordered(hiddenMeals),
    reminders,
    hydration,
  );
}
