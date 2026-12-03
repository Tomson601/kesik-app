import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';

void main() {
  test('all meals are visible by default', () {
    expect(AppSettings.defaults.visibleMeals, MealType.values);
    expect(AppSettings.defaults.themeMode, AppThemeMode.system);
  });

  test('meals can be hidden, but never all of them', () {
    var s = AppSettings.defaults
        .withMealVisible(MealType.snack, visible: false)
        .withMealVisible(MealType.lunch, visible: false)
        .withMealVisible(MealType.dinner, visible: false);
    expect(s.visibleMeals, [MealType.breakfast]);
    expect(s.withMealVisible(MealType.breakfast, visible: false), s);

    s = s.withMealVisible(MealType.lunch, visible: true);
    expect(s.visibleMeals, [MealType.breakfast, MealType.lunch]);
  });

  test('visibleOr falls back to the first visible meal', () {
    final s = AppSettings.defaults.withMealVisible(
      MealType.snack,
      visible: false,
    );
    expect(s.visibleOr(MealType.snack), MealType.breakfast);
    expect(s.visibleOr(MealType.dinner), MealType.dinner);
  });

  test('JSON round trip ignores unknown values', () {
    final s = AppSettings(
      themeMode: AppThemeMode.dark,
      hiddenMeals: {MealType.snack, MealType.lunch},
    );
    expect(AppSettings.fromJson(s.toJson()), s);
    expect(
      AppSettings.fromJson({
        'themeMode': 'neon',
        'hiddenMeals': ['brunch', 'snack'],
      }),
      AppSettings(hiddenMeals: {MealType.snack}),
    );
  });
}
