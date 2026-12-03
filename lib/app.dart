import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/strings.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_logo.dart';
import 'features/diary/presentation/diary_screen.dart';
import 'features/profile/presentation/onboarding_screen.dart';
import 'features/profile/presentation/profile_providers.dart';
import 'features/reminders/presentation/reminder_providers.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/settings/presentation/settings_providers.dart';

class KesikApp extends ConsumerWidget {
  const KesikApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(currentSettingsProvider.select((s) => s.themeMode));
    return MaterialApp(
      title: S.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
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
    // Keeps the scheduled reminders up to date while the app runs.
    ref.watch(reminderSyncProvider);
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
