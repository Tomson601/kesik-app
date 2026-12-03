import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/theme/app_theme.dart';
import 'package:kesik/features/profile/domain/user_profile.dart';
import 'package:kesik/features/profile/presentation/onboarding_screen.dart';
import 'package:kesik/features/profile/presentation/profile_providers.dart';
import 'package:kesik/features/settings/presentation/image_pack_providers.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_profile_repository.dart';

class FakeImagePackNotifier extends ImagePackNotifier {
  int downloads = 0;

  @override
  Future<ImagePackState> build() async =>
      const ImagePackState(ImagePackStatus.missing);

  @override
  Future<void> download() async => downloads++;
}

Future<FakeProfileRepository> pumpOnboarding(
  WidgetTester tester, {
  FakeImagePackNotifier? imagePack,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  final repo = FakeProfileRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileRepositoryProvider.overrideWith((ref) async => repo),
        if (imagePack != null) imagePackProvider.overrideWith(() => imagePack),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('full flow computes and saves a weight-loss goal', (
    tester,
  ) async {
    final repo = await pumpOnboarding(tester);

    expect(find.text('Witaj w Kęsiku'), findsOneWidget);
    await tester.tap(find.text('Zaczynamy'));
    await tester.pumpAndSettle();
    // Product images: online by default.
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Schudnąć'));
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mężczyzna'));
    // "Dalej" is disabled until body data is valid.
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    expect(find.text('Opowiedz o sobie'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Wiek'), '30');
    await tester.enterText(find.widgetWithText(TextField, 'Wzrost'), '180');
    await tester.enterText(find.widgetWithText(TextField, 'Masa ciała'), '80');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Umiarkowanie aktywny'));
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();

    expect(find.text('Twój dzienny cel'), findsOneWidget);
    expect(find.text('2260'), findsOneWidget);

    await tester.tap(find.text('Zapisz i zaczynamy'));
    await tester.pumpAndSettle();

    final saved = repo.profile!;
    expect(saved.goal, GoalType.lose);
    expect(saved.sex, Sex.male);
    expect(saved.weightKg, 80);
    expect(saved.goals!.kcal, 2260);
  });

  testWidgets('"no goal" saves right after the goal step', (tester) async {
    final repo = await pumpOnboarding(tester);

    await tester.tap(find.text('Zaczynamy'));
    await tester.pumpAndSettle();
    // Product images: online by default.
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bez celu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zapisz i zaczynamy'));
    await tester.pumpAndSettle();

    expect(repo.profile!.goal, GoalType.none);
    expect(repo.profile!.goals, isNull);
  });

  testWidgets('choosing the image pack starts the download after saving', (
    tester,
  ) async {
    final imagePack = FakeImagePackNotifier();
    final repo = await pumpOnboarding(tester, imagePack: imagePack);

    await tester.tap(find.text('Zaczynamy'));
    await tester.pumpAndSettle();
    expect(find.text('Zdjęcia produktów'), findsOneWidget);
    await tester.tap(find.textContaining('Pobierz pakiet'));
    await tester.tap(find.text('Dalej'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bez celu'));
    await tester.pumpAndSettle();
    expect(imagePack.downloads, 0, reason: 'nothing before saving');

    await tester.tap(find.text('Zapisz i zaczynamy'));
    await tester.pumpAndSettle();

    expect(repo.profile, isNotNull);
    expect(imagePack.downloads, 1);
  });
}
