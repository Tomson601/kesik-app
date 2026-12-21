import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../../diary/domain/meal_type.dart';
import '../../export/presentation/export_screen.dart';
import '../../product/presentation/my_products_screen.dart';
import '../../profile/presentation/onboarding_screen.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../recipes/presentation/my_recipes_screen.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../domain/app_settings.dart';
import '../../stats/presentation/weight_dialog.dart';
import '../../tracking/domain/tracking.dart';
import 'about_screen.dart';
import 'image_pack_providers.dart';
import 'settings_providers.dart';

/// Confirmation dialog; true when the user picks [action].
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: S.clearCache,
      body: S.clearCacheBody,
      action: S.clear,
    );
    if (!confirmed) return;
    final removed = await ref.read(dataControllerProvider).clearCache();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.clearCacheDone(removed))));
    }
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: S.deleteAll,
      body: S.deleteAllBody,
      action: S.deleteAllConfirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final navigator = Navigator.of(context);
    await ref.read(dataControllerProvider).deleteAll();
    // Back to the root, which now shows the onboarding.
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(currentSettingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final visible = settings.visibleMeals;

    return Scaffold(
      appBar: AppBar(title: const Text(S.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _Section(
            title: S.appearance,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(S.theme, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 8),
                    SegmentedButton<AppThemeMode>(
                      segments: [
                        for (final mode in AppThemeMode.values)
                          ButtonSegment(
                            value: mode,
                            label: Text(S.themeName(mode)),
                            icon: Icon(_themeIcon(mode)),
                          ),
                      ],
                      selected: {settings.themeMode},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) =>
                          notifier.setThemeMode(s.single),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _Section(
            title: S.diarySection,
            children: [
              ListTile(
                title: const Text(S.visibleMeals),
                subtitle: const Text(S.visibleMealsHint),
              ),
              for (final meal in MealType.values)
                SwitchListTile(
                  title: Text(S.mealType(meal)),
                  value: visible.contains(meal),
                  // The last visible meal cannot be switched off.
                  onChanged: visible.length == 1 && visible.contains(meal)
                      ? null
                      : (on) => notifier.setMealVisible(meal, visible: on),
                ),
              const Divider(indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.water_drop_outlined),
                title: const Text(S.waterGoal),
                trailing: DropdownButton<int>(
                  value: settings.hydration.goalMl,
                  underline: const SizedBox.shrink(),
                  onChanged: (ml) => notifier.setHydration(
                    settings.hydration.copyWith(goalMl: ml),
                  ),
                  items: [
                    for (final ml in {
                      ...waterGoalChoices,
                      settings.hydration.goalMl,
                    }.toList()..sort())
                      DropdownMenuItem(value: ml, child: Text(S.liters(ml))),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.local_drink_outlined),
                title: const Text(S.glassSize),
                trailing: DropdownButton<int>(
                  value: settings.hydration.glassMl,
                  underline: const SizedBox.shrink(),
                  onChanged: (ml) => notifier.setHydration(
                    settings.hydration.copyWith(glassMl: ml),
                  ),
                  items: [
                    for (final ml in {
                      ...HydrationSettings.glassChoices,
                      settings.hydration.glassMl,
                    }.toList()..sort())
                      DropdownMenuItem(value: ml, child: Text('$ml ml')),
                  ],
                ),
              ),
            ],
          ),
          _Section(
            title: S.reminders,
            children: [
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text(S.reminders),
                subtitle: Text(switch (settings.reminders.enabledCount) {
                  0 => S.remindersHint,
                  final n => S.remindersOn(n),
                }),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const RemindersScreen()),
              ),
            ],
          ),
          _Section(
            title: S.profileSection,
            children: [
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text(S.goalAndProfile),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(
                  context,
                  OnboardingScreen(initial: ref.read(profileProvider).value),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.monitor_weight_outlined),
                title: const Text(S.addWeight),
                onTap: () => recordWeight(context, ref),
              ),
            ],
          ),
          _Section(
            title: S.productsSection,
            children: [
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text(S.myProducts),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const MyProductsScreen()),
              ),
              ListTile(
                leading: const Icon(Icons.soup_kitchen_outlined),
                title: const Text(S.myRecipes),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const MyRecipesScreen()),
              ),
            ],
          ),
          _Section(
            title: S.dataSection,
            children: [
              ListTile(
                leading: const Icon(Icons.import_export_rounded),
                title: const Text(S.exportImport),
                subtitle: const Text(S.exportImportHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const ExportScreen()),
              ),
              const _ImagePackTile(),
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text(S.clearCache),
                onTap: () => _clearCache(context, ref),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_forever_outlined,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  S.deleteAll,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => _deleteAll(context, ref),
              ),
            ],
          ),
          _Section(
            title: S.infoSection,
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text(S.about),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _push(context, const AboutScreen()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static IconData _themeIcon(AppThemeMode mode) => switch (mode) {
    AppThemeMode.system => Icons.brightness_auto_outlined,
    AppThemeMode.light => Icons.light_mode_outlined,
    AppThemeMode.dark => Icons.dark_mode_outlined,
  };
}

/// Download / cancel / delete the offline product image pack.
class _ImagePackTile extends ConsumerWidget {
  const _ImagePackTile();

  Future<void> _download(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: S.imagePack,
      body: S.imagePackDownloadBody,
      action: S.download,
    );
    if (confirmed) await ref.read(imagePackProvider.notifier).download();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirm(
      context,
      title: S.imagePackDelete,
      body: S.imagePackDeleteBody,
      action: S.delete,
    );
    if (confirmed) await ref.read(imagePackProvider.notifier).delete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = ref.watch(imagePackProvider).value;
    const icon = Icon(Icons.photo_library_outlined);
    const title = Text(S.imagePack);
    if (pack == null) return const ListTile(leading: icon, title: title);

    return switch (pack.status) {
      ImagePackStatus.unavailable => const ListTile(
        leading: icon,
        title: title,
        subtitle: Text(S.imagePackUnavailable),
        enabled: false,
      ),
      ImagePackStatus.missing => ListTile(
        leading: icon,
        title: title,
        subtitle: Text(switch (pack.error) {
          ImagePackError.noConnection => S.imagePackNoConnection,
          ImagePackError.failed => S.imagePackFailed,
          null => '${S.imagePackMissing} ${S.imagePackSize}.',
        }),
        trailing: TextButton(
          onPressed: () => _download(context, ref),
          child: const Text(S.download),
        ),
      ),
      ImagePackStatus.downloading => ListTile(
        leading: icon,
        title: title,
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.imagePackDownloading(pack.progress)),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: pack.progress),
          ],
        ),
        trailing: TextButton(
          onPressed: ref.read(imagePackProvider.notifier).cancel,
          child: const Text(S.cancel),
        ),
      ),
      ImagePackStatus.ready => ListTile(
        leading: icon,
        title: title,
        subtitle: Text(S.imagePackReady(pack.sizeBytes)),
        trailing: TextButton(
          onPressed: () => _delete(context, ref),
          child: const Text(S.delete),
        ),
      ),
    };
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}
