import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/features/settings/domain/app_settings.dart';
import 'package:kesik/features/tracking/data/tracking_repository.dart';
import 'package:kesik/features/tracking/domain/tracking.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  group('HydrationSettings', () {
    test('json round trip and defaults', () {
      const s = HydrationSettings(goalMl: 3000, glassMl: 330);
      expect(HydrationSettings.fromJson(s.toJson()), s);
      expect(
        HydrationSettings.fromJson({'goalMl': -5, 'glassMl': 'x'}),
        HydrationSettings.defaults,
      );
    });

    test('is saved with the app settings', () {
      final settings = AppSettings.defaults.copyWith(
        hydration: const HydrationSettings(goalMl: 2500),
      );
      expect(AppSettings.fromJson(settings.toJson()), settings);
      // Settings saved before water tracking existed.
      expect(
        AppSettings.fromJson({'themeMode': 'dark'}).hydration,
        HydrationSettings.defaults,
      );
    });
  });

  group('TrackingRepository', () {
    late Database db;
    late TrackingRepository repository;

    setUp(() async {
      db = await openTestDatabase();
      repository = TrackingRepository(db);
    });
    tearDown(() => db.close());

    test('water adds up per day and the last glass can be undone', () async {
      await repository.addWater('2026-12-21', 250);
      await repository.addWater('2026-12-21', 500);
      await repository.addWater('2026-12-22', 250);
      expect((await repository.forDate('2026-12-21')).waterMl, 750);

      expect(await repository.undoWater('2026-12-21'), isTrue);
      expect((await repository.forDate('2026-12-21')).waterMl, 250);
      expect(await repository.undoWater('2026-12-20'), isFalse);
    });

    test('supplements are ticked once per day', () async {
      await repository.setTaken('2026-12-21', Supplement.creatine, true);
      await repository.setTaken('2026-12-21', Supplement.creatine, true);
      expect(
        (await repository.forDate('2026-12-21')).took(Supplement.creatine),
        isTrue,
      );
      await repository.setTaken('2026-12-21', Supplement.creatine, false);
      expect(await repository.forDate('2026-12-21'), DayTracking.empty);
    });

    test('range combines water and supplements', () async {
      await repository.addWater('2026-12-20', 300);
      await repository.setTaken('2026-12-21', Supplement.creatine, true);
      await repository.addWater('2026-12-25', 300);
      final days = await repository.between('2026-12-20', '2026-12-21');
      expect(days, {
        '2026-12-20': const DayTracking(waterMl: 300),
        '2026-12-21': const DayTracking(supplements: {Supplement.creatine}),
      });
    });
  });
}
