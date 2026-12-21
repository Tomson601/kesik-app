import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/strings.dart';
import '../data/export_files.dart';
import '../domain/backup.dart';
import 'export_providers.dart';

/// "Eksport i import": backup to JSON and back, CSV sheets, calendar file.
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  var _busy = false;

  Future<void> _run(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } catch (_) {
      _snack(S.exportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _share(Future<List<ExportFile>> Function() build) =>
      _run(() async {
        final files = await build();
        await ref
            .read(exportFilesProvider)
            .share(files, subject: S.exportSubject);
      });

  /// Picks and checks the file first; only the restore itself shows the
  /// progress bar (not the confirmation dialog).
  Future<void> _import() async {
    if (_busy) return;
    final controller = ref.read(exportControllerProvider);
    final String? text;
    try {
      text = await ref.read(exportFilesProvider).pickText();
    } catch (_) {
      _snack(S.importInvalid);
      return;
    }
    if (text == null) return;
    final Backup backup;
    try {
      backup = controller.readBackup(text);
    } on BackupException catch (e) {
      _snack(switch (e.error) {
        BackupError.invalid => S.importInvalid,
        BackupError.newerVersion => S.importNewer,
      });
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(S.importConfirmTitle),
        content: Text(
          S.importConfirmBody(S.shortDate(backup.exportedAt.toLocal())),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(S.importConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(() async {
      await controller.restore(backup);
      _snack(S.importDone);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(exportControllerProvider);
    final theme = Theme.of(context);

    Widget section(String title, List<Widget> children) => Padding(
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

    return Scaffold(
      appBar: AppBar(
        title: const Text(S.exportImport),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            section(S.backupSection, [
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text(S.exportBackup),
                subtitle: const Text(S.exportBackupHint),
                onTap: () =>
                    _share(() async => [await controller.backupFile()]),
              ),
              ListTile(
                leading: const Icon(Icons.settings_backup_restore_rounded),
                title: const Text(S.importBackup),
                subtitle: const Text(S.importBackupHint),
                onTap: _import,
              ),
            ]),
            section(S.sheetsSection, [
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: const Text(S.exportCsv),
                subtitle: const Text(S.exportCsvHint),
                onTap: () => _share(controller.csvFiles),
              ),
            ]),
            section(S.calendarSection, [
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text(S.exportIcs),
                subtitle: const Text(S.exportIcsHint),
                onTap: () => _share(() async => [await controller.icsFile()]),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                S.exportNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
