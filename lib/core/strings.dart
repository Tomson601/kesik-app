import 'package:intl/intl.dart';

import '../features/calendar/domain/calendar_event.dart';
import '../features/calendar/domain/calendar_view.dart';
import '../features/catalog/domain/generic_food.dart';
import '../features/diary/domain/meal_type.dart';
import '../features/product/domain/product_draft.dart';
import '../features/profile/domain/user_profile.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/stats/domain/stats.dart';
import 'format.dart';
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
  static const edit = 'Edytuj';
  static const delete = 'Usuń';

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

  static String itemsCount(int n) =>
      _plural(n, 'produkt', 'produkty', 'produktów');

  static String ingredientsCount(int n) =>
      _plural(n, 'składnik', 'składniki', 'składników');

  /// Polish plural: 1 produkt, 2–4 produkty (not 12–14), 5+ produktów.
  static String _plural(int n, String one, String few, String many) {
    if (n == 1) return '1 $one';
    final lastTwo = n % 100;
    final last = n % 10;
    if (last >= 2 && last <= 4 && (lastTwo < 12 || lastTwo > 14)) {
      return '$n $few';
    }
    return '$n $many';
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

  // User products
  static const myProducts = 'Moje produkty';
  static const myProductsEmpty =
      'Nie masz jeszcze własnych produktów. Dodaj produkt, którego nie ma w '
      'bazie, albo popraw dane istniejącego.';
  static const addOwnProduct = 'Dodaj własny produkt';
  static const ownBadge = 'Własny';
  static const newProduct = 'Nowy produkt';
  static const editProduct = 'Edytuj produkt';
  static const correctData = 'Popraw dane';
  static const correctionNote =
      'Zapiszesz własną wersję produktu. Dane z Open Food Facts nie nadpiszą '
      'Twoich zmian.';
  static const productNameField = 'Nazwa';
  static const brandField = 'Marka (opcjonalnie)';
  static const barcodeField = 'Kod kreskowy (opcjonalnie)';
  static const unitField = 'Jednostka';
  static const kcalField = 'Energia (kcal)';
  static const proteinField = 'Białko (g)';
  static const fatField = 'Tłuszcze (g)';
  static const carbsField = 'Węglowodany (g)';
  static const emptyMeansNoData = 'Puste pole oznacza „brak danych”.';
  static const portionsSection = 'Porcja i opakowanie (opcjonalnie)';
  static String servingField(NutritionUnit unit) => 'Porcja (${unit.symbol})';
  static String packageField(NutritionUnit unit) =>
      'Opakowanie (${unit.symbol})';
  static String unitName(NutritionUnit unit) => switch (unit) {
    NutritionUnit.grams => 'Gramy (g)',
    NutritionUnit.milliliters => 'Mililitry (ml)',
  };
  static const productSaved = 'Zapisano produkt';
  static const productDeleted = 'Usunięto produkt';
  static const deleteProduct = 'Usuń produkt';
  static String deleteProductConfirm(String name) =>
      'Usunąć „$name”? Wpisy w dzienniku zostaną bez zmian.';

  // Label OCR
  static const scanLabel = 'Skanuj etykietę';
  static const scanLabelHint =
      'Zrób zdjęcie tabeli wartości odżywczych, a Kęsik wypełni pola.';
  static const takePhoto = 'Zrób zdjęcie';
  static const chooseFromGallery = 'Wybierz z galerii';
  static const recognizing = 'Odczytuję etykietę…';
  static const labelNothingFound =
      'Nie udało się odczytać wartości. Zrób zdjęcie samej tabeli: prosto, z '
      'bliska i w dobrym świetle.';
  static String labelFilled(int n) =>
      'Uzupełniono $n z 4 wartości. Sprawdź je przed zapisem.';
  static const fromLabel = 'Z etykiety, sprawdź';
  static const cameraDenied =
      'Brak dostępu do aparatu. Zezwól na niego w ustawieniach telefonu albo '
      'wybierz zdjęcie z galerii.';
  static const labelError = 'Nie udało się odczytać zdjęcia.';
  static const photoError = 'Nie udało się wczytać zdjęcia.';

  // Photos of own products and dishes
  static const photo = 'Zdjęcie';
  static const photoHint = 'Dodaj zdjęcie produktu albo dania.';
  static const addPhoto = 'Dodaj zdjęcie';
  static const changePhoto = 'Zmień';
  static const removePhoto = 'Usuń';

  // Recipes
  static const myRecipes = 'Moje dania';
  static const myRecipesEmpty =
      'Nie masz jeszcze własnych dań. Dodaj przepis, a Kęsik policzy kalorie '
      'na 100 g i na porcję.';
  static const newRecipe = 'Nowe danie';
  static const editRecipe = 'Edytuj danie';
  static const recipeNameField = 'Nazwa dania';
  static const recipeBadge = 'Danie';
  static const recipeIngredients = 'Składniki';
  static const addIngredient = 'Dodaj składnik';
  static const noIngredients = 'Dodaj co najmniej jeden składnik.';
  static const pickIngredient = 'Wybierz składnik';
  static const cookedWeightField = 'Waga po ugotowaniu (g)';
  static String cookedWeightHint(String raw) =>
      'Zważ gotowe danie. Puste pole = suma składników ($raw).';
  static const servingsField = 'Liczba porcji (opcjonalnie)';
  static const recipeValues = 'Wartości odżywcze';
  static const per100g = '100 g';
  static const perServing = 'Porcja';
  static const wholeDish = 'Całość';
  static const recipePartial =
      'Niektóre składniki nie mają pełnych danych, wartości mogą być '
      'zaniżone.';
  static const recipeSaved = 'Zapisano danie';
  static const recipeDeleted = 'Usunięto danie';
  static const deleteRecipe = 'Usuń danie';
  static String deleteRecipeConfirm(String name) =>
      'Usunąć „$name”? Wpisy w dzienniku zostaną bez zmian.';
  static const removeIngredient = 'Usuń składnik';
  static String invalidRecipeNumber(num max) => 'Podaj wartość od 0 do $max.';
  static const scanError = 'Nie udało się pobrać produktu.';

  static String fieldError(ProductFieldError error, {num? max}) =>
      switch (error) {
        ProductFieldError.required => 'To pole jest wymagane.',
        ProductFieldError.invalidBarcode => invalidBarcode,
        ProductFieldError.notANumber => 'Podaj liczbę.',
        ProductFieldError.outOfRange => 'Podaj wartość od 0 do $max.',
        ProductFieldError.macrosOver100 =>
          'Suma makroskładników przekracza 100 g.',
      };

  // Add to diary
  static const addToDiary = 'Dodaj do dziennika';
  static String amountLabel(NutritionUnit unit) => 'Ilość (${unit.symbol})';
  static const meal = 'Posiłek';
  static const invalidAmount = 'Podaj ilość większą od 0.';
  static String amountTooLarge(String max) => 'Maksymalnie $max na wpis.';
  static const portionPreview = 'W tej porcji';
  static const quickServing = 'Porcja';
  static const quickPackage = 'Opakowanie';
  static const quickWhole = 'Całość';
  static String addToDiaryKcal(String kcal) => 'Dodaj · $kcal';
  static const addedToDiary = 'Dodano do dziennika';
  static const portionCount = 'Liczba porcji';
  static const less = 'Mniej';
  static const more = 'Więcej';
  static String totalAmount(String count, String amount, String total) =>
      '$count × $amount = $total';

  // Catalog (generic foods and dishes)
  static const catalog = 'Katalog potraw';
  static const catalogHint = 'Dania, zupy, owoce, fast food i więcej';
  static const allCategories = 'Wszystko';
  static const allStores = 'Wszystkie sklepy';
  static String foodCategory(FoodCategory c) => switch (c) {
    FoodCategory.mains => 'Dania główne',
    FoodCategory.soups => 'Zupy',
    FoodCategory.sides => 'Dodatki',
    FoodCategory.salads => 'Sałatki',
    FoodCategory.breakfast => 'Śniadania',
    FoodCategory.desserts => 'Desery',
    FoodCategory.fastFood => 'Fast food',
    FoodCategory.stations => 'Sklepy i stacje',
    FoodCategory.baked => 'Pieczywo',
    FoodCategory.fruit => 'Owoce',
    FoodCategory.vegetables => 'Warzywa i strączki',
    FoodCategory.meatFish => 'Mięso i ryby',
    FoodCategory.dairy => 'Nabiał',
    FoodCategory.grains => 'Zboża',
    FoodCategory.extras => 'Dodatki do potraw',
  };
  static String portionOf(String amount) => 'porcja $amount';
  static const genericBadge = 'Katalog';

  // Dish recognition
  static const dishRecognition = 'Rozpoznawanie dania';
  static const dishPhoto = 'Zdjęcie dania';
  static const dishPhotoHint =
      'Zrób zdjęcie talerza z góry, w dobrym świetle. Kęsik zaproponuje danie, '
      'a gramaturę potwierdzisz sam.';
  static const dishRecognizing = 'Rozpoznaję danie…';
  static const dishSuggestions = 'Co to jest?';
  static const dishUncertain =
      'Nie jestem pewien. Wybierz właściwe danie albo wyszukaj je.';
  static const dishNotRecognized = 'Nie rozpoznano dania';
  static const dishNotRecognizedBody =
      'Spróbuj zrobić zdjęcie z bliska albo wyszukaj danie ręcznie.';
  static String dishUnknownToCatalog(String label) =>
      'Model widzi „$label”, ale nie ma tego dania w katalogu. Wyszukaj je '
      'ręcznie.';
  static const dishRecognitionError = 'Nie udało się rozpoznać zdjęcia.';
  static const dishSearchInstead = 'Żadne z tych, wyszukam';
  static const dishOtherPhoto = 'Inne zdjęcie';
  static const dishRecognitionNote =
      'Rozpoznawanie działa na telefonie, bez internetu. Wartości są '
      'przybliżone (USDA), sprawdź gramaturę przed zapisem.';

  // Planner
  static const planner = 'Plan posiłków';
  static const addToPlan = 'Dodaj do planu';
  static const planForDay = 'Zaplanuj na dzień';
  static String addToPlanKcal(String day, String kcal) =>
      'Do planu · $day · $kcal';
  static String plannedFor(String day) => 'Zaplanowano na $day';
  static String shortDate(DateTime d) => DateFormat('d MMM', 'pl_PL').format(d);
  static String longDate(DateTime d) =>
      DateFormat('EEEE, d MMMM', 'pl_PL').format(d);
  static const previousMonth = 'Poprzedni miesiąc';
  static const nextMonth = 'Następny miesiąc';
  static const nothingPlanned = 'Nic nie zaplanowano';
  static String planKcalOfGoal(String kcal, String goal) =>
      'Zaplanowano $kcal z $goal kcal';
  static const moveToDiary = 'Przenieś do dziennika';
  static const moveAllToDiary = 'Przenieś cały dzień do dziennika';
  static const movedToDiary = 'Przeniesiono do dziennika';
  static const clearDay = 'Wyczyść plan dnia';
  static const autoPlan = 'Zaplanuj automatycznie';
  static const autoPlanBody =
      'Kęsik ułoży posiłki pod Twój dzienny cel kcal i makro z katalogu potraw '
      'i Twoich dań. Działa bez internetu.';
  static const useMyRecipes = 'Uwzględnij moje dania';
  static const skipPlannedDays = 'Pomiń dni, które mają już plan';
  static const autoPlanGenerate = 'Ułóż plan';
  static const autoPlanAgain = 'Losuj ponownie';
  static const autoPlanNothing = 'Wszystkie wybrane dni mają już plan.';
  static const autoPlanSaved = 'Zapisano plan';
  static const autoPlanNote =
      'Plan to propozycja: wartości są przybliżone, porcje możesz zmienić.';
  static String monthTitle(DateTime d) {
    final text = DateFormat('LLLL yyyy', 'pl_PL').format(d);
    return text[0].toUpperCase() + text.substring(1);
  }

  // Reminders
  static const reminders = 'Powiadomienia';
  static const remindersHint =
      'Posiłki, woda, kreatyna, białko, trening, plan na jutro i ważenie.';
  static String remindersOn(int count) =>
      'Włączone: ${_plural(count, 'rodzaj', 'rodzaje', 'rodzajów')}';
  static const mealReminders = 'Przypomnienia o posiłkach';
  static const mealRemindersHint =
      'Z zaplanowanymi daniami, jeśli są. Bez przypomnienia, gdy posiłek '
      'jest już w dzienniku.';
  static const planReminder = 'Zaplanuj jutro';
  static const planReminderHint =
      'Wieczorem, tylko gdy na jutro nie ma jeszcze planu.';
  static const weighInReminder = 'Cotygodniowe ważenie';
  static const weighInDay = 'Dzień';
  static const reminderTime = 'Godzina';
  static String weekdayName(int weekday) => const [
    'Poniedziałek',
    'Wtorek',
    'Środa',
    'Czwartek',
    'Piątek',
    'Sobota',
    'Niedziela',
  ][weekday - 1];
  static String clockTime(int minutes) =>
      '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';
  static const notificationsDenied =
      'Brak zgody na powiadomienia. Możesz ją włączyć w ustawieniach '
      'telefonu.';
  static const remindersNote =
      'Powiadomienia mogą przyjść z kilkuminutowym opóźnieniem (oszczędzanie '
      'baterii). Jeśli nie przychodzą, sprawdź ustawienia baterii dla Kęsika.';
  static String mealReminderTitle(MealType meal) => switch (meal) {
    MealType.breakfast => 'Pora na śniadanie',
    MealType.lunch => 'Pora na obiad',
    MealType.dinner => 'Pora na kolację',
    MealType.snack => 'Pora na przekąskę',
  };
  static const mealReminderBody = 'Nie zapomnij zapisać posiłku w Kęsiku.';
  static String mealReminderPlanned(String names, String kcal) =>
      'W planie: $names ($kcal)';
  static const planReminderTitle = 'Plan na jutro';
  static const planReminderBody =
      'Na jutro nie masz jeszcze planu posiłków. Ułóż go w minutę.';
  static const weighInReminderTitle = 'Czas na ważenie';
  static const weighInReminderBody =
      'Zważ się rano, na czczo, i zapisz wagę w Kęsiku.';
  static const reminderChannel = 'Przypomnienia';
  static const reminderChannelDescription =
      'Posiłki, woda, suplementy, trening, kalendarz i ważenie';

  // Reminders: water, supplements, protein, workouts
  static const waterReminder = 'Picie wody';
  static String waterReminderHint(int goalMl) =>
      'Co jakiś czas, aż wypijesz ${liters(goalMl)}. Z przyciskiem '
      '„+ szklanka” w powiadomieniu.';
  static const waterFrom = 'Od';
  static const waterTo = 'Do';
  static const waterEvery = 'Co ile';
  static String intervalName(int minutes) => switch (minutes) {
    60 => 'co godzinę',
    90 => 'co 1,5 godziny',
    _ when minutes % 60 == 0 => 'co ${minutes ~/ 60} godziny',
    _ => 'co $minutes min',
  };
  static const waterReminderTitle = 'Czas na wodę';
  static String waterReminderBody(int glassMl, int goalMl) =>
      'Wypij szklankę ($glassMl ml). Dzienny cel: ${liters(goalMl)}.';
  static const waterAction = '+ szklanka';
  static const creatineReminder = 'Kreatyna';
  static const creatineReminderHint =
      'Codziennie o stałej porze. Bez przypomnienia, gdy już odhaczona.';
  static const creatineReminderTitle = 'Kreatyna';
  static const creatineReminderBody = 'Pora na dzienną porcję kreatyny.';
  static const creatineAction = 'Wzięta';
  static const proteinReminder = 'Białko';
  static const proteinReminderHint =
      'Wieczorem, tylko gdy brakuje białka do dziennego celu.';
  static const proteinReminderTitle = 'Białko na dziś';
  static String proteinReminderMissing(String grams) =>
      'Brakuje $grams białka do celu. Może shake albo twarożek?';
  static String proteinReminderGoal(String grams) =>
      'Sprawdź, czy dobijasz do celu białka ($grams).';
  static const proteinReminderBody =
      'Pamiętaj o białku: odżywka, nabiał, mięso albo strączki.';
  static const workoutReminder = 'Trening';
  static const workoutReminderHint =
      'W dni z treningiem w planie, dopóki nie odhaczysz wszystkich ćwiczeń.';
  static String workoutReminderTitle(String name) => 'Dziś trening: $name';
  static String workoutReminderBody(int exercises) =>
      '${exercisesCount(exercises)} do odhaczenia w Kęsiku.';
  static const watchTitle = 'Powiadomienia na zegarku';
  static const watchBody =
      'Jeśli masz smartwatch sparowany z telefonem (Wear OS, Galaxy Watch, '
      'opaska przez jej aplikację, Apple Watch), przypomnienia pojawią się '
      'też na nim, a przyciski „+ szklanka” i „Wzięta” zadziałają z '
      'nadgarstka. Sprawdź, czy aplikacja zegarka pokazuje powiadomienia '
      'z Kęsika.';
  static String eventReminderBody(
    CalendarEvent event,
    DateTime day,
    DateTime today,
  ) {
    final diff = DateTime(
      day.year,
      day.month,
      day.day,
    ).difference(today).inDays;
    final when = switch (diff) {
      0 => 'Dziś',
      1 => 'Jutro',
      _ => DateFormat('EEEE, d MMMM', 'pl_PL').format(day),
    };
    return event.allDay
        ? '$when, cały dzień'
        : '$when, ${timeRange(event.start, event.end)}';
  }

  // Navigation
  static const navDiary = 'Dziennik';
  static const navCalendar = 'Kalendarz';
  static const navTraining = 'Trening';

  // Water and supplements
  static const water = 'Woda';
  static String waterOfGoal(int ml, int goalMl) => '$ml z ${liters(goalMl)}';
  static const waterUndo = 'Cofnij ostatnią szklankę';
  static const creatine = 'Kreatyna';
  static const waterGoal = 'Dzienny cel wody';
  static const glassSize = 'Szklanka';
  static String liters(int ml) => '${formatNumber(ml / 1000)} l';

  // Calendar
  static const calendarLoadError = 'Nie udało się wczytać kalendarza.';
  static const calendarViewMenu = 'Widok';
  static String calendarViewName(CalendarView view) => switch (view) {
    CalendarView.schedule => 'Harmonogram',
    CalendarView.day => 'Dzień',
    CalendarView.threeDays => '3 dni',
    CalendarView.week => 'Tydzień',
    CalendarView.month => 'Miesiąc',
  };
  static const goToToday = 'Dziś';
  static const previousPeriod = 'Wstecz';
  static const nextPeriod = 'Dalej';
  static const newEvent = 'Nowy wpis';
  static String moreEvents(int n) => '+$n';
  static const untitled = '(bez tytułu)';
  static const allDay = 'Cały dzień';
  static String timeRange(int start, int end) =>
      '${clockTime(start)} – ${clockTime(end % (24 * 60))}';
  static const scheduleEmpty =
      'Nic nie zaplanowano na najbliższe tygodnie. Dodaj wpis przyciskiem +.';
  static const eventTitleHint = 'Dodaj tytuł';
  static const eventTitleRequired = 'Wpisz tytuł.';
  static const eventStart = 'Początek';
  static const eventEnd = 'Koniec';
  static const eventEndBeforeStart = 'Koniec musi być po początku.';
  static String repeatName(EventRepeat repeat) => switch (repeat) {
    EventRepeat.none => 'Nie powtarza się',
    EventRepeat.daily => 'Codziennie',
    EventRepeat.weekly => 'Co tydzień',
    EventRepeat.monthly => 'Co miesiąc',
    EventRepeat.yearly => 'Co roku',
  };
  static const noReminder = 'Bez przypomnienia';
  static String reminderBeforeName(int minutes, {required bool allDay}) {
    if (allDay) {
      return switch (minutes) {
        0 => 'W dniu wydarzenia o 9:00',
        1440 => 'Dzień wcześniej o 9:00',
        10080 => 'Tydzień wcześniej o 9:00',
        _ => '${minutes ~/ 1440} dni wcześniej o 9:00',
      };
    }
    return switch (minutes) {
      0 => 'W chwili rozpoczęcia',
      < 60 => '$minutes min wcześniej',
      60 => '1 godz. wcześniej',
      1440 => '1 dzień wcześniej',
      _ when minutes % 1440 == 0 => '${minutes ~/ 1440} dni wcześniej',
      _ => '${minutes ~/ 60} godz. wcześniej',
    };
  }

  static const eventNotesHint = 'Dodaj opis';
  static const eventSaved = 'Dodano do kalendarza';
  static const eventUpdated = 'Zapisano zmiany';
  static const eventDeleted = 'Usunięto wpis';
  static const deleteEventTitle = 'Usunąć wpis?';
  static const deleteEventBody = 'Wpis zniknie z kalendarza.';
  static const deleteRepeatingEventBody =
      'To wydarzenie się powtarza. Usunięte zostaną wszystkie jego terminy.';
  static const eventColorNames = [
    'Pawi',
    'Pomidorowy',
    'Flaming',
    'Mandarynkowy',
    'Bananowy',
    'Szałwiowy',
    'Bazyliowy',
    'Jagodowy',
    'Lawendowy',
    'Winogronowy',
    'Grafitowy',
  ];

  // Training
  static const training = 'Trening';
  static const editPlan = 'Plan';
  static const trainingLoadError = 'Nie udało się wczytać planu treningowego.';
  static const noPlanTitle = 'Brak planu treningowego';
  static const noPlanBody =
      'Ułóż plan na tydzień: przypisz treningi do dni i dodaj ćwiczenia. '
      'Potem codziennie odhaczasz, co zrobione.';
  static const createPlan = 'Ułóż plan';
  static const restDay = 'Odpoczynek';
  static const restDayHint =
      'Na ten dzień nie ma treningu w planie. Regeneracja też się liczy.';
  static const workoutComplete = 'Trening zaliczony!';
  static const noExercises = 'Ten trening nie ma jeszcze ćwiczeń.';
  static const checkAll = 'Odhacz wszystko';
  static const uncheckAll = 'Odznacz wszystko';
  static String exercisesDone(int done, int total) =>
      'Zrobione: $done z $total';
  static String exercisesCount(int n) =>
      _plural(n, 'ćwiczenie', 'ćwiczenia', 'ćwiczeń');
  static String setsCount(int n) => _plural(n, 'seria', 'serie', 'serii');
  static String weightKg(double kg) => '${formatNumber(kg)} kg';
  static const weeklyPlan = 'Plan tygodniowy';
  static const weeklyPlanHint =
      'Plan powtarza się co tydzień. Dni bez treningu to odpoczynek.';
  static const workoutName = 'Nazwa treningu';
  static const workoutNameHint = 'np. Push, Nogi, FBW';
  static const workoutNameRequired = 'Wpisz nazwę treningu.';
  static const noExercisesYet =
      'Dodaj ćwiczenia przyciskiem na dole. Kolejność zmienisz, '
      'przeciągając za uchwyt.';
  static const addExercise = 'Dodaj ćwiczenie';
  static const editExercise = 'Ćwiczenie';
  static const exerciseName = 'Nazwa';
  static const exerciseNameHint = 'np. Przysiad ze sztangą';
  static const sets = 'Serie';
  static const reps = 'Powtórzenia';
  static const exerciseWeight = 'Ciężar (opcjonalnie)';
  static const makeRestDay = 'Ustaw jako odpoczynek';
  static const planSaved = 'Zapisano plan';
  static String workoutEventTitle(String name) => 'Trening: $name';

  // Training cycle (weeks A / B / C)
  static const trainingCycle = 'Cykl tygodni';
  static String cycleName(int length) => switch (length) {
    1 => 'Bez cyklu',
    2 => 'A / B',
    _ => 'A / B / C',
  };
  static String cycleHint(int length) =>
      'Tygodnie zmieniają się co poniedziałek: '
      '${[for (var w = 0; w < length; w++) String.fromCharCode(0x41 + w)].join(' → ')}'
      ' → A…';
  static const currentWeekIs = 'Ten tydzień to';
  static String weekName(int week) =>
      'Tydzień ${String.fromCharCode(0x41 + week)}';

  // Plan as a text file
  static const planExport = 'Eksportuj plan (.txt)';
  static const planImport = 'Importuj plan (.txt)';
  static const planExportSubject = 'Kęsik – plan treningowy';
  static const planImportFailed = 'Nie udało się otworzyć pliku.';
  static const planImportErrorTitle = 'Nie da się wczytać planu';
  static String planTextLine(int line, String message) =>
      'Linia $line: $message';
  static const planImportConfirmTitle = 'Zastąpić plan?';
  static String planImportConfirmBody(int days, int cycle) =>
      'Plan z pliku: ${_plural(days, 'dzień treningowy', 'dni treningowe', 'dni treningowych')}'
      '${cycle > 1 ? ', cykl ${cycleName(cycle)}' : ''}. Obecny plan zostanie '
      'zastąpiony. Ćwiczenia o tych samych nazwach zachowają historię '
      'odhaczeń.';
  static const planImportConfirm = 'Zastąp';
  static const planImported = 'Wczytano plan';
  static const planTextHeader = [
    'Kęsik – plan treningowy',
    'Format: DZIEŃ: nazwa treningu, pod spodem ćwiczenia od myślnika:',
    '- Nazwa ćwiczenia | 4 x 8-10 | 60 kg',
    'Serie i ciężar są opcjonalne. Linie z # to komentarze.',
    'CYKL: 1 = ten sam plan co tydzień, 2 = tygodnie A/B, 3 = A/B/C.',
  ];
  static const planTextNoDays = '(odpoczynek cały tydzień)';
  static const planTextBadCycle = 'cykl może mieć od 1 do 3 tygodni.';
  static String planTextBadWeek(String line) =>
      'nieznany tydzień „$line” (dozwolone A, B, C).';
  static const planTextExerciseFirst =
      'ćwiczenie przed nazwą dnia. Najpierw np. „PONIEDZIAŁEK: Push”.';
  static String planTextUnknownDay(String day) => 'nieznany dzień „$day”.';
  static const planTextDuplicateDay = 'ten dzień już był w tym tygodniu.';
  static const planTextUnknownLine =
      'nie rozumiem tej linii. Dzień zapisz jako „DZIEŃ: nazwa”, ćwiczenie '
      'od myślnika.';
  static const planTextEmpty = 'Plik nie zawiera żadnego dnia treningowego.';
  static String planTextWeekBeyondCycle(int length) =>
      'Plik ma tygodnie spoza cyklu (CYKL: $length).';
  static const planTextNoExerciseName = 'ćwiczenie bez nazwy.';

  // Export / import
  static const exportImport = 'Eksport i import';
  static const exportImportHint = 'Kopia zapasowa, arkusze CSV, kalendarz';
  static const backupSection = 'Kopia zapasowa';
  static const exportBackup = 'Eksportuj kopię';
  static const exportBackupHint =
      'Wszystkie dane w jednym pliku .json. Zapisz go na Dysku lub wyślij '
      'sobie mailem.';
  static const importBackup = 'Przywróć z kopii';
  static const importBackupHint =
      'Wczytaj plik .json z Kęsika, np. po zmianie telefonu.';
  static const importConfirmTitle = 'Przywrócić kopię?';
  static String importConfirmBody(String date) =>
      'Kopia z $date zastąpi wszystkie obecne dane w aplikacji. Tego nie '
      'da się cofnąć.';
  static const importConfirm = 'Przywróć';
  static const importDone = 'Przywrócono dane z kopii';
  static const importInvalid = 'To nie jest plik kopii Kęsika.';
  static const importNewer =
      'Kopia pochodzi z nowszej wersji Kęsika. Zaktualizuj aplikację.';
  static const sheetsSection = 'Arkusze';
  static const exportCsv = 'Eksportuj do CSV';
  static const exportCsvHint =
      'Dziennik, waga, woda i treningi do Excela lub Arkuszy Google.';
  static const calendarSection = 'Kalendarz';
  static const exportIcs = 'Eksportuj kalendarz (.ics)';
  static const exportIcsHint =
      'Wpisy i treningi. Zaimportujesz je w Kalendarzu Google '
      '(Ustawienia → Importuj) lub w Outlooku.';
  static const exportNote =
      'Kopia nie zawiera zdjęć produktów ani pobranej bazy zdjęć. Pliki '
      'tworzy telefon, nic nie trafia na serwer.';
  static const exportSubject = 'Kęsik – eksport danych';
  static const exportFailed = 'Nie udało się przygotować pliku.';
  static const csvYes = 'tak';
  static const csvNo = 'nie';
  static const csvDiaryHeader = [
    'Data',
    'Posiłek',
    'Produkt',
    'Ilość',
    'Jednostka',
    'kcal',
    'Białko (g)',
    'Tłuszcze (g)',
    'Węglowodany (g)',
  ];
  static const csvWeightHeader = ['Data', 'Waga (kg)'];
  static const csvTrackingHeader = ['Data', 'Woda (ml)', 'Kreatyna'];
  static const csvTrainingHeader = [
    'Data',
    'Trening',
    'Ćwiczenie',
    'Serie',
    'Powtórzenia',
    'Ciężar (kg)',
    'Zrobione',
  ];

  // Settings
  static const settings = 'Ustawienia';
  static const appearance = 'Wygląd';
  static const theme = 'Motyw';
  static String themeName(AppThemeMode mode) => switch (mode) {
    AppThemeMode.system => 'Systemowy',
    AppThemeMode.light => 'Jasny',
    AppThemeMode.dark => 'Ciemny',
  };
  static const diarySection = 'Dziennik';
  static const visibleMeals = 'Widoczne posiłki';
  static const visibleMealsHint =
      'Ukryty posiłek i tak pojawi się w dniu, w którym ma wpisy.';
  static const profileSection = 'Profil';
  static const productsSection = 'Produkty i dania';
  static const dataSection = 'Dane';
  static const infoSection = 'Informacje';
  static const clearCache = 'Wyczyść pamięć pobranych produktów';
  static const clearCacheBody =
      'Produkty pobrane z internetu zostaną pobrane ponownie, gdy będą '
      'potrzebne. Dziennik, własne produkty i dania zostaną.';
  static const clear = 'Wyczyść';
  static String clearCacheDone(int n) => 'Usunięto z pamięci: ${itemsCount(n)}';
  static const deleteAll = 'Usuń wszystkie dane';
  static const deleteAllBody =
      'Usuniesz dziennik, profil i cel, wagę, własne produkty i dania, '
      'plan posiłków, kalendarz, wodę i suplementy, plan treningowy oraz '
      'ustawienia. Tego nie da się cofnąć.';
  static const deleteAllConfirm = 'Usuń wszystko';

  // Offline image pack
  static const imagePackSize = 'ok. 110 MB';
  static const imagePack = 'Zdjęcia produktów offline';
  static const imagePackMissing =
      'Nie pobrano. Zdjęcia ładują się z internetu.';
  static String imagePackReady(int bytes) =>
      'Pobrano (${megabytes(bytes)}). Zdjęcia działają bez internetu.';
  static String imagePackDownloading(double progress) =>
      'Pobieranie… ${(progress * 100).floor()}%';
  static const imagePackUnavailable = 'Niedostępne w tej wersji aplikacji.';
  static const imagePackNoConnection =
      'Brak połączenia. Pobieranie przerwane, spróbuj ponownie.';
  static const imagePackFailed = 'Nie udało się pobrać zdjęć.';
  static const download = 'Pobierz';
  static const imagePackDownloadBody =
      'Pakiet zdjęć zajmuje $imagePackSize. Najlepiej pobierz go przez '
      'Wi-Fi. Pobieranie trwa w tle.';
  static const imagePackDelete = 'Usunąć zdjęcia offline?';
  static const imagePackDeleteBody =
      'Zdjęcia produktów będą ładowane z internetu. Pakiet możesz pobrać '
      'ponownie w każdej chwili.';
  static String megabytes(int bytes) => '${(bytes / 1000000).round()} MB';

  // Statistics
  static const stats = 'Statystyki';
  static String rangeLabel(StatsRange range) => '${range.days} dni';
  static const calories = 'Kalorie';
  static const avgPerDay = 'średnio dziennie';
  static String goalLabel(String kcal) => 'Cel: $kcal';
  static const noEntriesInRange =
      'Brak wpisów w tym okresie. Dodawaj posiłki w dzienniku, a tu pojawią '
      'się statystyki.';
  static String daysCount(int n) => n == 1 ? '1 dzień' : '$n dni';
  static String onTarget(int n, int logged) =>
      'W normie (±10% celu): $n z ${daysCount(logged)} z wpisami';
  static const streak = 'Seria';
  static const streakHint = 'z rzędu z wpisami';
  static const loggedDays = 'Dni z wpisami';
  static String outOf(int n, int total) => '$n z $total';
  static const macrosAverage = 'Makroskładniki (średnio)';
  static String goalGrams(String grams) => 'cel $grams';
  static const topProducts = 'Najczęściej jedzone';
  static String timesEaten(int n, String kcal) => '$n× · $kcal';
  static const weightSection = 'Waga';
  static const addWeight = 'Zapisz wagę';
  static const weightDialogTitle = 'Dzisiejsza waga';
  static const weightField = 'Masa ciała (kg)';
  static const noWeight =
      'Zapisuj wagę co kilka dni, a zobaczysz tu wykres zmian.';
  static String latestWeight(String kg, String date) =>
      'Ostatni pomiar: $kg ($date)';
  static String weightChange(String change, int days) =>
      '$change w ${daysCount(days)}';
  static const weightSaved = 'Zapisano wagę';
  static const goalUpdateTitle = 'Przeliczyć cel?';
  static String goalUpdateBody(String current, String next) =>
      'Twoja waga się zmieniła. Nowy dzienny cel: $next (teraz $current).';
  static const goalUpdateApply = 'Przelicz';
  static const keepGoal = 'Zostaw';
  static const goalUpdated = 'Zaktualizowano cel';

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
  static const stepDataTitle = 'Zdjęcia produktów';
  static const stepDataBody =
      'Baza produktów jest w aplikacji i działa bez internetu. Zdjęcia możesz '
      'ładować na bieżąco albo pobrać od razu. Zmienisz to w ustawieniach.';
  static const dataOnlineTitle = 'Z internetu';
  static const dataOnlineBody =
      'Zdjęcia ładują się, gdy są potrzebne. Nie zajmują miejsca na start.';
  static const dataOfflineTitle = 'Pobierz pakiet ($imagePackSize)';
  static const dataOfflineBody =
      'Zdjęcia działają bez internetu. Pobieranie ruszy w tle, najlepiej '
      'przez Wi-Fi.';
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
  static const catalogSourceTitle = 'Katalog potraw';
  static const catalogSourceBody =
      'Wartości odżywcze potraw i produktów ogólnych: USDA FoodData Central '
      '(FNDDS, SR Legacy), domena publiczna. Fast food: tabele wartości '
      'odżywczych McDonald’s Polska i KFC Polska; wartości przybliżone, '
      'receptury mogą się zmieniać.';
  static const recognitionSourceTitle = 'Rozpoznawanie dań';
  static const recognitionSourceBody =
      'Model AIY Vision Classifier Food V1 (Google), licencja Apache 2.0. '
      'Zdjęcie jest analizowane tylko w telefonie.';
  static const inflectionTitle = 'Odmiana słów';
  static const inflectionBody =
      'Wyszukiwarka rozpoznaje odmianę wyrazów dzięki słownikowi PoliMorf '
      '(Instytut Podstaw Informatyki PAN, licencja BSD).';
}
