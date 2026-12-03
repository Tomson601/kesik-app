/// Unit in which a product is measured. Nutrition values are per 100 of it.
enum NutritionUnit {
  grams('g'),
  milliliters('ml');

  const NutritionUnit(this.symbol);

  /// Short symbol shown in the UI and stored in the database.
  final String symbol;

  static NutritionUnit fromSymbol(String? symbol) =>
      symbol == milliliters.symbol ? milliliters : grams;
}
