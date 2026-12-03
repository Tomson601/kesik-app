# Kęsik

Mobilna aplikacja do kontroli diety (w stylu Fitatu). Użytkownik skanuje kod kreskowy, etykietę lub zdjęcie posiłku i dostaje nazwę produktu, skład oraz makro (kcal, białko, tłuszcze, węglowodany), a potem zapisuje to w dzienniku posiłków.

Autor: Tomasz Jarko (GitHub: Tomson601). Projekt studencki / portfolio.

## Stack

- **Flutter (Dart)**, cel główny: Android. iOS później, więc nie używaj niczego, co działa tylko na Androidzie, bez abstrakcji.
- Stan aplikacji: `flutter_riverpod` (bez code-gen).
- Lokalna baza: `sqflite`.
- Sieć: `http`.
- Skaner kodów: `mobile_scanner`.
- OCR etykiet: `google_mlkit_text_recognition`.
- Model rozpoznawania dań (później): `tflite_flutter` + model `.tflite` w `assets/models/`.

Nie dodawaj nowych zależności bez krótkiego uzasadnienia w odpowiedzi. Preferuj oficjalne lub popularne pakiety z pub.dev.

## Komendy

```bash
flutter pub get          # zależności
flutter run              # uruchom na podłączonym telefonie (debugowanie USB)
flutter analyze          # lint, musi przechodzić bez błędów
dart format .            # formatowanie
flutter test             # testy
flutter build apk --release
```

Po każdej zmianie w kodzie uruchom `flutter analyze` i `flutter test`.

## Struktura (feature-first)

```
lib/
  main.dart
  app.dart                 # MaterialApp, routing, motyw
  core/
    db/                    # sqflite: otwieranie bazy, migracje
    network/               # klient HTTP, obsługa błędów
    models/                # wspólne modele (Product, Nutriments, Meal...)
  features/
    scanner/               # ekran kamery, kody kreskowe
    label_ocr/             # OCR tabeli wartości odżywczych
    food_recognition/      # model TFLite do zdjęć dań (faza 3)
    product/               # szczegóły produktu, repozytorium produktów
    diary/                 # dziennik posiłków, podsumowanie dnia
    settings/
test/                      # odwzorowuje strukturę lib/
assets/
  models/
  db/                      # opcjonalna prepakowana baza produktów
```

W każdym feature: `data/` (repozytoria, źródła danych), `domain/` (modele, logika), `presentation/` (widgety, providery).

## Konwencje

- Kod, nazwy, komentarze i commity: **po angielsku**. Teksty w UI: **po polsku** (trzymaj je w jednym miejscu, żeby dało się później dodać i18n).
- Wartości odżywcze zawsze przechowuj **na 100 g / 100 ml**. Porcję przeliczaj dopiero w dzienniku (gramatura × wartość / 100).
- Modele niemutowalne, z `fromJson` / `toJson` i `copyWith`.
- Brakujące dane z API to normalna sytuacja: pola makro są nullable, a UI pokazuje „brak danych”, a nie 0.
- Małe, testowalne funkcje. Parsery (JSON z API, tekst z OCR) muszą mieć testy jednostkowe.

## Dane

### Open Food Facts
- Produkt po kodzie: `GET https://world.openfoodfacts.org/api/v2/product/{barcode}.json`
- Zawsze wysyłaj nagłówek `User-Agent: Kesik/<wersja> (github.com/Tomson601)`. OFF tego wymaga.
- Pobieraj tylko potrzebne pola (parametr `fields=`), np. `product_name,brands,ingredients_text_pl,ingredients_text,nutriments,image_front_small_url`.
- Dane OFF są na licencji ODbL: w aplikacji (ekran „O aplikacji”) musi być informacja o źródle danych.

### Offline-first
- Strategia: najpierw lokalna baza, potem API. Każdy pobrany produkt zapisuj w cache w sqflite.
- Brak internetu nie może crashować aplikacji. Pokaż komunikat i pozwól dodać produkt ręcznie.

### Produkty ogólne (bez kodu)
- Tabele wartości odżywczych (USDA FoodData Central / IŻŻ) jako lokalna baza w `assets/db/`. Faza 3.

## Plan (fazy)

1. **MVP:** skaner kodów → Open Food Facts → ekran produktu → dodanie do dziennika z gramaturą → podsumowanie dnia (kcal + makro).
2. **Offline i ręczne dodawanie:** cache, wyszukiwarka lokalna, własne produkty, OCR etykiety jako uzupełnianie brakującego produktu.
3. **AI:** rozpoznawanie dań ze zdjęcia (model TFLite) z ręcznym potwierdzeniem gramatury przez użytkownika.

Pracuj w kolejności faz. Nie zaczynaj fazy 3, dopóki MVP nie działa na telefonie.

## Zasady

- Nigdy nie commituj kluczy API, plików `.env`, `key.properties` ani keystore'ów (są w `.gitignore`).
- Przed większą zmianą (nowy feature, zmiana schematu bazy) napisz krótki plan i poczekaj na akceptację.
- Zmiana schematu bazy = nowa migracja, nigdy edycja istniejącej.
- Uprawnienia (kamera) proś dopiero w momencie użycia i obsłuż odmowę.
