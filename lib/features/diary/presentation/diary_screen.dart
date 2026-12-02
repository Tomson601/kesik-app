import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format.dart';
import '../../../core/strings.dart';
import '../../scanner/presentation/scanner_screen.dart';
import '../../settings/presentation/about_screen.dart';
import '../domain/diary_date.dart';
import '../domain/diary_entry.dart';
import '../domain/meal_type.dart';
import '../domain/nutrition_calc.dart';
import 'diary_providers.dart';

class DiaryScreen extends ConsumerWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = ref.watch(selectedDateProvider);
    final entries = ref.watch(diaryEntriesProvider);
    final today = dateOnly(DateTime.now());
    final notifier = ref.read(selectedDateProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(dayLabel(date, today)),
        actions: [
          IconButton(
            tooltip: S.previousDay,
            icon: const Icon(Icons.chevron_left),
            onPressed: notifier.previous,
          ),
          IconButton(
            tooltip: S.nextDay,
            icon: const Icon(Icons.chevron_right),
            onPressed: date.isBefore(today) ? notifier.next : null,
          ),
          PopupMenuButton<void>(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: const Text(S.about),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const ScannerScreen())),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text(S.scan),
      ),
      body: entries.when(
        data: (list) => _DiaryBody(entries: list),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(S.diaryLoadError),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => ref.invalidate(diaryEntriesProvider),
                child: const Text(S.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Dziś", "Wczoraj" or e.g. "poniedziałek, 1 grudnia".
String dayLabel(DateTime date, DateTime today) {
  final diff = today.difference(dateOnly(date)).inDays;
  if (diff == 0) return S.today;
  if (diff == 1) return S.yesterday;
  return DateFormat('EEEE, d MMMM', 'pl_PL').format(date);
}

class _DiaryBody extends ConsumerStatefulWidget {
  const _DiaryBody({required this.entries});

  final List<DiaryEntry> entries;

  @override
  ConsumerState<_DiaryBody> createState() => _DiaryBodyState();
}

class _DiaryBodyState extends ConsumerState<_DiaryBody> {
  /// Entries swiped away but possibly still in the (reloading) provider data.
  /// A dismissed Dismissible must leave the tree immediately. Ids are never
  /// reused (AUTOINCREMENT), so the set does not need clearing.
  final _removedIds = <int>{};

  Future<void> _delete(DiaryEntry entry) async {
    final id = entry.id;
    if (id == null) return;
    setState(() => _removedIds.add(id));
    final controller = ref.read(diaryControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.delete(id);
    } catch (_) {
      if (mounted) setState(() => _removedIds.remove(id));
      messenger.showSnackBar(const SnackBar(content: Text(S.genericError)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: const Text(S.entryDeleted),
        action: SnackBarAction(
          label: S.undo,
          onPressed: () => controller.add(entry),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries
        .where((e) => !_removedIds.contains(e.id))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        SummaryCard(summary: NutritionSummary.of(entries)),
        const SizedBox(height: 8),
        for (final type in MealType.values)
          _MealSection(
            type: type,
            entries: entries.where((e) => e.mealType == type).toList(),
            onDelete: _delete,
          ),
      ],
    );
  }
}

class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.summary});

  final NutritionSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.daySummary, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              formatKcal(summary.kcal.value),
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Macro(label: S.protein, total: summary.protein),
                _Macro(label: S.fat, total: summary.fat),
                _Macro(label: S.carbs, total: summary.carbs),
              ],
            ),
            if (summary.isPartial) ...[
              const SizedBox(height: 12),
              Text(
                S.partialData,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  const _Macro({required this.label, required this.total});

  final String label;
  final MacroTotal total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          Text(formatGrams(total.value), style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({
    required this.type,
    required this.entries,
    required this.onDelete,
  });

  final MealType type;
  final List<DiaryEntry> entries;
  final ValueChanged<DiaryEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kcal = NutritionSummary.of(entries).kcal.value;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.mealType(type),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (entries.isNotEmpty)
                Text(formatKcal(kcal), style: theme.textTheme.bodyMedium),
            ],
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                S.emptyMeal,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          for (final entry in entries)
            Dismissible(
              key: ValueKey(entry.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                color: theme.colorScheme.errorContainer,
                child: Icon(
                  Icons.delete_outline,
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
              onDismissed: (_) => onDelete(entry),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(entry.productName),
                subtitle: Text(formatGrams(entry.grams)),
                trailing: Text(formatKcal(entry.portion.kcal)),
              ),
            ),
        ],
      ),
    );
  }
}
