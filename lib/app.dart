import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_logo.dart';
import 'features/diary/presentation/diary_screen.dart';
import 'features/profile/presentation/onboarding_screen.dart';
import 'features/profile/presentation/profile_providers.dart';

class KesikApp extends StatelessWidget {
  const KesikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const _HomeGate(),
    );
  }
}

/// Shows the onboarding until a profile is saved, then the diary.
class _HomeGate extends ConsumerWidget {
  const _HomeGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (profile) {
        AsyncData(value: null) => const OnboardingScreen(),
        AsyncData() || AsyncError() => const DiaryScreen(),
        _ => const Scaffold(body: Center(child: AppLogo(size: 96))),
      },
    );
  }
}
