import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../calendar/data/calendar_repository.dart';
import '../../diary/data/diary_repository.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../stats/data/weight_repository.dart';
import '../../tracking/data/tracking_repository.dart';
import '../../training/data/training_repository.dart';
import '../data/backup_repository.dart';
import '../data/export_files.dart';
import '../domain/backup.dart';
import '../domain/csv.dart';
import '../domain/ics.dart';

final exportFilesProvider = Provider<ExportFiles>(
  (ref) => PlatformExportFiles(),
);

/// Dates covering all data.
const _from = '0000-01-01';
const _to = '9999-12-31';

/// File names: `kesik-<what>-<date>.<ext>`.
String exportFileName(String what, DateTime now, String ext) {
  final d =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  return 'kesik-$what-$d.$ext';
}

/// Builds export files and restores backups.
class ExportController {
  ExportController(this._ref, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Ref _ref;
  final DateTime Function() _clock;

  Future<ExportFile> backupFile() async {
    final db = await _ref.read(databaseProvider.future);
    final backup = await BackupRepository(db).export();
    return ExportFile(
      exportFileName('kopia', _clock(), 'json'),
      backup.encode(),
    );
  }

  Future<List<ExportFile>> csvFiles() async {
    final db = await _ref.read(databaseProvider.future);
    final now = _clock();
    final training = TrainingRepository(db);
    return [
      ExportFile(
        exportFileName('dziennik', now, 'csv'),
        diaryCsv(await DiaryRepository(db).entriesBetween(_from, _to)),
        bom: true,
      ),
      ExportFile(
        exportFileName('waga', now, 'csv'),
        weightCsv(await WeightRepository(db).between(_from, _to)),
        bom: true,
      ),
      ExportFile(
        exportFileName('woda', now, 'csv'),
        trackingCsv(await TrackingRepository(db).between(_from, _to)),
        bom: true,
      ),
      ExportFile(
        exportFileName('trening', now, 'csv'),
        trainingCsv(
          await training.loadPlan(),
          await training.checksBetween(_from, _to),
        ),
        bom: true,
      ),
    ];
  }

  Future<ExportFile> icsFile() async {
    final db = await _ref.read(databaseProvider.future);
    final now = _clock();
    return ExportFile(
      exportFileName('kalendarz', now, 'ics'),
      buildIcs(
        await CalendarRepository(db).all(),
        plan: await TrainingRepository(db).loadPlan(),
        now: now,
      ),
    );
  }

  /// Parses [text]; throws [BackupException] when it cannot be restored.
  Backup readBackup(String text) =>
      Backup.decode(text, maxSchemaVersion: schemaVersion);

  /// Replaces all data with [backup] and reloads the app state.
  Future<void> restore(Backup backup) async {
    final db = await _ref.read(databaseProvider.future);
    await BackupRepository(db).restore(backup);
    refreshUserData(_ref);
  }
}

final exportControllerProvider = Provider<ExportController>(
  ExportController.new,
);
