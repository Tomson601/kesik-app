enum MealType {
  breakfast,
  lunch,
  dinner,
  snack;

  /// Stable value stored in the database.
  String get dbValue => name;

  static MealType fromDbValue(String value) =>
      MealType.values.firstWhere((m) => m.name == value, orElse: () => snack);
}

/// Suggests a meal type for an entry added at [time].
MealType defaultMealTypeFor(DateTime time) {
  final hour = time.hour;
  if (hour >= 5 && hour < 11) return MealType.breakfast;
  if (hour >= 11 && hour < 17) return MealType.lunch;
  if (hour >= 17 && hour < 22) return MealType.dinner;
  return MealType.snack;
}
