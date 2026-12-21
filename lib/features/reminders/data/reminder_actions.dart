import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_database.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracking/data/tracking_repository.dart';
import '../../tracking/domain/tracking.dart';
import '../domain/reminder_schedule.dart';

/// Carries out [action] for the day [date] (`yyyy-MM-dd`).
Future<void> runReminderAction(
  Database db,
  ReminderAction action,
  String date,
) async {
  final tracking = TrackingRepository(db);
  switch (action) {
    case ReminderAction.addWater:
      final settings = await SettingsRepository(db).load();
      await tracking.addWater(date, settings.hydration.glassMl);
    case ReminderAction.takeCreatine:
      await tracking.setTaken(date, Supplement.creatine, true);
  }
}

/// The action and day of a tapped notification button, or null for a tap
/// on the notification itself.
(ReminderAction, String)? parseReminderResponse(NotificationResponse r) {
  final action = ReminderAction.fromName(r.actionId);
  final date = r.payload;
  if (action == null || date == null || date.isEmpty) return null;
  return (action, date);
}

/// Handles a notification button tapped while the app is not running (or
/// from a smartwatch): runs in its own isolate, so it opens the database
/// itself. The app refreshes its data when it comes back to the foreground.
@pragma('vm:entry-point')
Future<void> onReminderActionInBackground(NotificationResponse response) async {
  final parsed = parseReminderResponse(response);
  if (parsed == null) return;
  DartPluginRegistrant.ensureInitialized();
  try {
    final db = await openAppDatabase();
    await runReminderAction(db, parsed.$1, parsed.$2);
  } catch (e) {
    debugPrint('Notification action failed: $e');
  }
}
