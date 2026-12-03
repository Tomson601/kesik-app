import '../features/diary/domain/meal_type.dart';
import '../features/profile/domain/user_profile.dart';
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

  // Onboarding / profile
  static const welcomeTitle = 'Witaj w Kęsiku';
  static const welcomeBody =
      'Skanuj produkty, zapisuj posiłki i sprawdzaj, ile zostało Ci na dziś. '
      'Najpierw kilka pytań, żeby dobrać Twój cel.';
  static const start = 'Zaczynamy';
  static const next = 'Dalej';
  static const back = 'Wstecz';
  static const save = 'Zapisz';
  static const saveAndStart = 'Zapisz i zaczynamy';
  static const stepGoalTitle = 'Jaki masz cel?';
  static const stepGoalBody = 'Możesz go później zmienić w ustawieniach.';
  static const stepBodyTitle = 'Opowiedz o sobie';
  static const stepBodyBody =
      'Na tej podstawie oszacujemy Twoje dzienne zapotrzebowanie.';
  static const stepActivityTitle = 'Jak bardzo jesteś aktywny?';
  static const stepActivityBody =
      'Licz ruch w ciągu całego dnia: pracę, spacery i treningi.';
  static const stepSummaryTitle = 'Twój dzienny cel';
  static const stepSummaryBody =
      'Wyliczony wzorem Mifflina-St Jeora. Możesz go dostosować.';
  static const pace = 'Tempo';
  static const sex = 'Płeć';
  static const age = 'Wiek';
  static const height = 'Wzrost';
  static const weight = 'Masa ciała';
  static const years = 'lat';
  static const cm = 'cm';
  static const kg = 'kg';
  static const adjust = 'Dostosuj';
  static const recalculate = 'Przelicz ponownie';
  static const bmrLabel = 'Podstawowa przemiana materii';
  static const tdeeLabel = 'Całkowite zapotrzebowanie';
  static const disclaimer =
      'To orientacyjny szacunek, nie porada medyczna. Jeśli masz choroby '
      'przewlekłe, jesteś w ciąży lub karmisz piersią, skonsultuj cel z '
      'lekarzem lub dietetykiem.';
  static String clampedWarning(int kcal) =>
      'Cel podniesiono do $kcal kcal. Niższego spożycia nie zalecamy bez '
      'opieki specjalisty.';
  static String invalidRange(num min, num max, String unit) =>
      'Podaj wartość od $min do $max $unit.';
  static const noGoalSummary =
      'Bez celu: będziesz widzieć, ile zjadasz, bez limitu kalorii.';
  static const goalAndProfile = 'Cel i profil';
  static const profileSaved = 'Zapisano cel';

  static String goalTitle(GoalType goal) => switch (goal) {
    GoalType.lose => 'Schudnąć',
    GoalType.maintain => 'Utrzymać wagę',
    GoalType.gain => 'Przytyć / zbudować masę',
    GoalType.none => 'Bez celu',
  };

  static String goalDescription(GoalType goal) => switch (goal) {
    GoalType.lose => 'Umiarkowany deficyt kalorii',
    GoalType.maintain => 'Jem tyle, ile spalam',
    GoalType.gain => 'Lekka nadwyżka kalorii',
    GoalType.none => 'Chcę tylko zapisywać, co jem',
  };

  static String paceLabel(GoalPace pace) => switch (pace) {
    GoalPace.slow => 'Spokojnie · ok. 0,25 kg/tydz.',
    GoalPace.normal => 'Szybciej · ok. 0,5 kg/tydz.',
  };

  static String sexLabel(Sex sex) => switch (sex) {
    Sex.male => 'Mężczyzna',
    Sex.female => 'Kobieta',
    Sex.unspecified => 'Nie podaję',
  };

  static String activityTitle(ActivityLevel level) => switch (level) {
    ActivityLevel.sedentary => 'Siedzący',
    ActivityLevel.light => 'Lekko aktywny',
    ActivityLevel.moderate => 'Umiarkowanie aktywny',
    ActivityLevel.active => 'Aktywny',
    ActivityLevel.veryActive => 'Bardzo aktywny',
  };

  static String activityDescription(ActivityLevel level) => switch (level) {
    ActivityLevel.sedentary => 'Praca przy biurku, mało ruchu',
    ActivityLevel.light => 'Spacery, trening 1–2 razy w tygodniu',
    ActivityLevel.moderate => 'Trening 3–4 razy w tygodniu',
    ActivityLevel.active => 'Trening 5–6 razy w tygodniu lub praca fizyczna',
    ActivityLevel.veryActive => 'Codzienny intensywny wysiłek',
  };

  // Search
  static const searchHint = 'Szukaj produktu lub marki';
  static const searchTitle = 'Dodaj produkt';
  static const recentProducts = 'Ostatnio oglądane';
  static const searchEmptyStart =
      'Wpisz nazwę produktu. Wyszukiwarka działa bez internetu.';
  static const noResults =
      'Nic nie znaleziono. Spróbuj innej nazwy albo zeskanuj kod kreskowy.';
  static const searchError = 'Nie udało się przeszukać bazy produktów.';
  static String per100Short(NutritionUnit unit) => '100 ${unit.symbol}';
  static const offlineDbTitle = 'Baza offline';
  static const offlineDbBody =
      'Aplikacja zawiera bazę polskich produktów z Open Food Facts, dzięki '
      'której wyszukiwanie i skanowanie działa bez internetu. Baza jest '
      'utworem pochodnym udostępnianym na licencji ODbL. Zdjęcia produktów '
      'pochodzą z Open Food Facts i są udostępniane na licencji CC BY-SA 3.0.';
  static const inflectionTitle = 'Odmiana słów';
  static const inflectionBody =
      'Wyszukiwarka rozpoznaje odmianę wyrazów dzięki słownikowi PoliMorf '
      '(Instytut Podstaw Informatyki PAN, licencja BSD).';
}
