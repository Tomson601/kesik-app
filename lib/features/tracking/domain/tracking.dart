/// Supplements that can be ticked off once a day.
enum Supplement {
  creatine;

  static Supplement? fromName(String? name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// Daily water goals offered in the settings, in ml.
const waterGoalChoices = [1500, 2000, 2500, 3000, 3500, 4000];

/// Daily water goal and the amount added with one tap.
class HydrationSettings {
  const HydrationSettings({this.goalMl = 2000, this.glassMl = 250});

  static const defaults = HydrationSettings();

  /// Choices offered in the settings.
  static const glassChoices = [150, 200, 250, 330, 500];

  final int goalMl;
  final int glassMl;

  static int _positive(Object? value, int fallback, {int max = 10000}) =>
      value is int && value > 0 && value <= max ? value : fallback;

  factory HydrationSettings.fromJson(Map<String, dynamic> json) =>
      HydrationSettings(
        goalMl: _positive(json['goalMl'], defaults.goalMl),
        glassMl: _positive(json['glassMl'], defaults.glassMl, max: 2000),
      );

  Map<String, dynamic> toJson() => {'goalMl': goalMl, 'glassMl': glassMl};

  HydrationSettings copyWith({int? goalMl, int? glassMl}) => HydrationSettings(
    goalMl: goalMl ?? this.goalMl,
    glassMl: glassMl ?? this.glassMl,
  );

  @override
  bool operator ==(Object other) =>
      other is HydrationSettings &&
      other.goalMl == goalMl &&
      other.glassMl == glassMl;

  @override
  int get hashCode => Object.hash(goalMl, glassMl);
}

/// Water drunk and supplements taken on one day.
class DayTracking {
  const DayTracking({this.waterMl = 0, this.supplements = const {}});

  static const empty = DayTracking();

  final int waterMl;
  final Set<Supplement> supplements;

  bool took(Supplement s) => supplements.contains(s);

  @override
  bool operator ==(Object other) =>
      other is DayTracking &&
      other.waterMl == waterMl &&
      other.supplements.length == supplements.length &&
      other.supplements.containsAll(supplements);

  @override
  int get hashCode =>
      Object.hash(waterMl, Object.hashAllUnordered(supplements));
}
