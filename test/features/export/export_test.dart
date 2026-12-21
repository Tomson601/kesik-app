import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kesik/core/db/app_database.dart';
import 'package:kesik/core/models/nutriments.dart';
import 'package:kesik/features/calendar/data/calendar_repository.dart';
import 'package:kesik/features/calendar/domain/calendar_event.dart';
import 'package:kesik/features/diary/domain/diary_entry.dart';
import 'package:kesik/features/diary/domain/meal_type.dart';
import 'package:kesik/features/export/data/backup_repository.dart';
import 'package:kesik/features/export/domain/backup.dart';
import 'package:kesik/features/export/domain/csv.dart';
import 'package:kesik/features/export/domain/ics.dart';
import 'package:kesik/features/stats/domain/weight_entry.dart';
import 'package:kesik/features/tracking/data/tracking_repository.dart';
import 'package:kesik/features/tracking/domain/tracking.dart';
import 'package:kesik/features/training/domain/workout.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../helpers/test_database.dart';

void main() {
  group('CSV', () {
    test('fields: separator, quotes, decimal comma, booleans', () {
      expect(
        toCsv([
          ['a;b', 'say "hi"', 1.5, 2.0, 0.125, null, true, 7],
        ]),
        '"a;b";"say ""hi""";1,5;2;0,13;;tak;7\r\n',
      );
      expect(csvField('line\nbreak'), '"line\nbreak"');
    });

    test('diary with portion values', () {
      final csv = diaryCsv([
        DiaryEntry(
          productName: 'Skyr',
          amount: 150,
          mealType: MealType.breakfast,
          date: '2026-12-21',
          createdAt: DateTime(2026, 12, 21),
          per100: const Nutriments(kcal: 64, protein: 11, fat: 0, carbs: 4),
        ),
      ]);
      final lines = csv.split('\r\n');
      expect(lines.first, startsWith('Data;Posiłek;Produkt'));
      expect(lines[1], '2026-12-21;Śniadanie;Skyr;150;g;96;16,5;0;6');
    });

    test('weight, water and training', () {
      expect(
        weightCsv([const WeightEntry(date: '2026-12-21', kg: 80.4)]),
        'Data;Waga (kg)\r\n2026-12-21;80,4\r\n',
      );
      expect(
        trackingCsv({
          '2026-12-22': const DayTracking(waterMl: 500),
          '2026-12-21': const DayTracking(
            waterMl: 2000,
            supplements: {Supplement.creatine},
          ),
        }),
        'Data;Woda (ml);Kreatyna\r\n'
        '2026-12-21;2000;tak\r\n'
        '2026-12-22;500;nie\r\n',
      );
      const plan = WorkoutPlan([
        WorkoutDay(
          weekday: 1,
          name: 'Push',
          exercises: [
            Exercise(
              id: 1,
              name: 'Wyciskanie',
              sets: 4,
              reps: '6',
              weightKg: 70,
            ),
            Exercise(id: 2, name: 'Pompki'),
          ],
        ),
      ]);
      expect(
        trainingCsv(plan, {
          '2026-12-21': {1},
          // A Tuesday: no workout planned, so no rows.
          '2026-12-22': {1},
        }).split('\r\n').skip(1).where((l) => l.isNotEmpty).toList(),
        [
          '2026-12-21;Push;Wyciskanie;4;6;70;tak',
          '2026-12-21;Push;Pompki;;;;nie',
        ],
      );
    });
  });

  group('ICS', () {
    final now = DateTime.utc(2026, 12, 21, 10, 30);

    test('timed, all-day, repeating events with alarms', () {
      final ics = buildIcs([
        const CalendarEvent(
          id: 1,
          title: 'Dietetyk; wizyta',
          notes: 'Zabrać wyniki,\nbadania',
          date: '2026-12-22',
          startMinute: 600,
          endMinute: 645,
          repeat: EventRepeat.monthly,
          remindBefore: 30,
        ),
        const CalendarEvent(
          id: 2,
          title: 'Wigilia',
          date: '2026-12-24',
          remindBefore: 24 * 60,
        ),
        const CalendarEvent(
          id: 3,
          title: 'Do północy',
          date: '2026-12-25',
          startMinute: 1380,
          endMinute: 1440,
        ),
      ], now: now);
      final lines = ics.split('\r\n');
      expect(lines.first, 'BEGIN:VCALENDAR');
      expect(lines.where((l) => l == 'BEGIN:VEVENT'), hasLength(3));
      expect(lines, contains('DTSTART:20261222T100000'));
      expect(lines, contains('DTEND:20261222T104500'));
      expect(lines, contains(r'SUMMARY:Dietetyk\; wizyta'));
      expect(lines, contains(r'DESCRIPTION:Zabrać wyniki\,\nbadania'));
      expect(lines, contains('RRULE:FREQ=MONTHLY'));
      expect(lines, contains('TRIGGER:-PT0H30M'));
      expect(lines, contains('DTSTART;VALUE=DATE:20261224'));
      expect(lines, contains('DTEND;VALUE=DATE:20261225'));
      // A day before at 9:00 = 15 hours before midnight.
      expect(lines, contains('TRIGGER:-PT15H0M'));
      expect(lines, contains('DTEND:20261226T000000'));
      expect(lines, contains('DTSTAMP:20261221T103000Z'));
      expect(ics, endsWith('END:VCALENDAR\r\n'));
    });

    test('workouts repeat weekly from their next day', () {
      final ics = buildIcs(
        const [],
        plan: const WorkoutPlan([
          WorkoutDay(
            weekday: DateTime.wednesday,
            name: 'Nogi',
            exercises: [Exercise(name: 'Przysiad')],
          ),
          WorkoutDay(weekday: DateTime.monday, name: 'Push'),
        ]),
        // Monday.
        now: DateTime(2026, 12, 21, 12),
      );
      expect(ics, contains('SUMMARY:Trening: Nogi'));
      expect(ics, contains('DTSTART;VALUE=DATE:20261223'));
      expect(ics, contains('DTSTART;VALUE=DATE:20261221'));
      expect(ics, contains('RRULE:FREQ=WEEKLY'));
      expect(ics, contains('DESCRIPTION:Przysiad'));
    });

    test('long lines are folded without splitting characters', () {
      final line = 'SUMMARY:${'ż' * 60}';
      final folded = foldIcsLine(line);
      final parts = folded.split('\r\n');
      expect(parts.length, greaterThan(1));
      for (final p in parts) {
        expect(utf8.encode(p).length, lessThanOrEqualTo(75));
      }
      expect(folded.replaceAll('\r\n ', ''), line);
      expect(foldIcsLine('SHORT'), 'SHORT');
    });
  });

  group('Backup', () {
    test('rejects files that are not backups', () {
      for (final text in ['nope', '[]', '{"format":"other"}']) {
        expect(
          () => Backup.decode(text, maxSchemaVersion: schemaVersion),
          throwsA(
            isA<BackupException>().having(
              (e) => e.error,
              'error',
              BackupError.invalid,
            ),
          ),
        );
      }
    });

    test('rejects backups from a newer app', () {
      final text = Backup(
        schemaVersion: schemaVersion + 1,
        exportedAt: DateTime(2026),
        tables: const {},
      ).encode();
      expect(
        () => Backup.decode(text, maxSchemaVersion: schemaVersion),
        throwsA(
          isA<BackupException>().having(
            (e) => e.error,
            'error',
            BackupError.newerVersion,
          ),
        ),
      );
    });

    group('repository', () {
      late Database db;

      setUp(() async => db = await openTestDatabase());
      tearDown(() => db.close());

      test('export and restore bring the data back', () async {
        final calendar = CalendarRepository(db);
        await calendar.save(
          const CalendarEvent(title: 'Basen', date: '2026-12-22', color: 3),
        );
        await TrackingRepository(db).addWater('2026-12-21', 500);
        await db.insert('products', {
          'barcode': 'own-1',
          'name': 'Mój chleb',
          'source': 'user',
          'photo_path': '/gone/photo.jpg',
          'fetched_at': 0,
        });
        await db.insert('products', {
          'barcode': '590',
          'name': 'Z sieci',
          'source': 'off',
          'fetched_at': 0,
        });

        final repository = BackupRepository(
          db,
          clock: () => DateTime(2026, 12, 21),
          fileExists: (_) => false,
        );
        final backup = await repository.export();
        // Downloaded products are only a cache.
        expect(backup.tables['products']!.single['barcode'], 'own-1');
        final text = backup.encode();

        await calendar.save(
          const CalendarEvent(title: 'Po kopii', date: '2026-12-23'),
        );
        await repository.restore(
          Backup.decode(text, maxSchemaVersion: schemaVersion),
        );

        expect((await calendar.all()).map((e) => e.title), ['Basen']);
        expect(
          (await TrackingRepository(db).forDate('2026-12-21')).waterMl,
          500,
        );
        final products = await db.query('products');
        expect(products.single['name'], 'Mój chleb');
        // The photo file does not exist on this phone.
        expect(products.single['photo_path'], isNull);
      });

      test('unknown tables and columns are skipped', () async {
        final backup = Backup(
          schemaVersion: schemaVersion,
          exportedAt: DateTime(2026),
          tables: {
            'weight_log': [
              {
                'date': '2026-12-01',
                'weight_kg': 80.5,
                'created_at': 0,
                'from_future': 'x',
              },
            ],
            'future_table': [
              {'a': 1},
            ],
          },
        );
        await BackupRepository(db).restore(backup);
        final rows = await db.query('weight_log');
        expect(rows.single['weight_kg'], 80.5);
      });
    });
  });
}
