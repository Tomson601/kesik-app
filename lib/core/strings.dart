import '../features/diary/domain/meal_type.dart';
import 'models/nutrition_unit.dart';

/// All user-facing (Polish) UI strings live here, so i18n can be added later.
abstract final class S {
  static const appName = 'Kęsik';

  // Common
  static const noData = 'brak danych';
  static const retry = 'Spróbuj ponownie';
  static const cancel = 'Anuluj';
  static const ok = 'OK';
  static const genericError = 'Coś poszło nie tak.';

  // Diary
  static const today = 'Dziś';
  static const yesterday = 'Wczoraj';
  static const previousDay = 'Poprzedni dzień';
  static const nextDay = 'Następny dzień';
  static const scan = 'Skanuj';
  static const add = 'Dodaj';
  static const menu = 'Menu';
  static const kcalEaten = 'kcal zjedzone';
  static const kcalLeft = 'kcal zostało';
  static const kcalOver = 'kcal ponad cel';
  static const weekdaysShort = ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'];
  static const previousWeek = 'Poprzedni tydzień';
  static const nextWeek = 'Następny tydzień';

  static String itemsCount(int n) {
    if (n == 1) return '1 produkt';
    final lastTwo = n % 100;
    final last = n % 10;
    if (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14)) {
      return '$n produkty';
    }
    return '$n produktów';
  }

  static const daySummary = 'Podsumowanie dnia';
  static const protein = 'Białko';
  static const fat = 'Tłuszcze';
  static const carbs = 'Węglowodany';
  static const energy = 'Energia';
  static const partialData =
      'Niektóre produkty nie mają pełnych danych, suma może być zaniżona.';
  static const emptyMeal = 'Nic nie dodano';
  static const entryDeleted = 'Usunięto wpis';
  static const undo = 'Cofnij';
  static const diaryLoadError = 'Nie udało się wczytać dziennika.';

  static String mealType(MealType type) => switch (type) {
    MealType.breakfast => 'Śniadanie',
    MealType.lunch => 'Obiad',
    MealType.dinner => 'Kolacja',
    MealType.snack => 'Przekąska',
  };

  // Scanner
  static const scannerTitle = 'Zeskanuj kod kreskowy';
  static const scannerHint = 'Skieruj aparat na kod kreskowy produktu';
  static const torch = 'Latarka';
  static const enterBarcode = 'Wpisz kod ręcznie';
  static const barcodeLabel = 'Kod kreskowy';
  static const invalidBarcode = 'Kod powinien mieć od 6 do 14 cyfr.';
  static const search = 'Szukaj';
  static const cameraPermissionDenied =
      'Brak dostępu do aparatu. Zezwól na dostęp do aparatu w ustawieniach '
      'telefonu albo wpisz kod ręcznie.';
  static const cameraUnavailable =
      'Nie udało się uruchomić aparatu. Możesz wpisać kod ręcznie.';

  // Product
  static const productTitle = 'Produkt';
  static const unnamedProduct = 'Produkt bez nazwy';
  static String per100(NutritionUnit unit) =>
      'Wartości odżywcze w 100 ${unit.symbol}';
  static const energyShare = 'Udział energii z makroskładników';
  static const kcal = 'kcal';
  static const ingredients = 'Skład';
  static const barcode = 'Kod';
  static const noConnection =
      'Brak połączenia z internetem, a tego produktu nie ma jeszcze w '
      'pamięci telefonu.';
  static const productNotFound =
      'Nie znaleziono produktu w bazie Open Food Facts.';
  static const addManually = 'Dodaj produkt ręcznie';
  static const manualAddComingSoon =
      'Ręczne dodawanie produktów pojawi się wkrótce.';

  // Add to diary
  static const addToDiary = 'Dodaj do dziennika';
  static String amountLabel(NutritionUnit unit) => 'Ilość (${unit.symbol})';
  static const meal = 'Posiłek';
  static const invalidAmount = 'Podaj ilość większą od 0.';
  static const portionPreview = 'W tej porcji';
  static const quickServing = 'Porcja';
  static const quickPackage = 'Opakowanie';
  static String addToDiaryKcal(String kcal) => 'Dodaj · $kcal';
  static const addedToDiary = 'Dodano do dziennika';

  // About
  static const about = 'O aplikacji';
  static const tagline = 'Licz kęsy, nie stresuj się.';
  static const version = 'Wersja';
  static const dataSourceTitle = 'Źródło danych';
  static const dataSourceBody =
      'Dane o produktach pochodzą z bazy Open Food Facts '
      '(openfoodfacts.org), tworzonej przez społeczność i udostępnianej na '
      'licencji Open Database License (ODbL). Dane mogą być niepełne lub '
      'zawierać błędy.';
}
