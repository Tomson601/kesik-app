import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/strings.dart';
import '../domain/reminder_schedule.dart';

/// Shows [Reminder]s as local notifications.
abstract interface class ReminderService {
  /// Asks for the notification permission; true when granted.
  Future<bool> requestPermission();

  /// Replaces all scheduled reminders with [reminders] (nothing happens
  /// when they are the same as last time).
  Future<void> schedule(List<Reminder> reminders);
}

/// [ReminderService] on flutter_local_notifications. Reminders are one-off
/// notifications (not repeating ones), so each can carry that day's plan;
/// the app schedules the next days again whenever it starts.
class LocalReminderService implements ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;
  List<Reminder>? _scheduled;

  static const _channelId = 'reminders';

  Future<void> _init() => _ready ??= () async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      debugPrint('Local time zone unknown, using Europe/Warsaw: $e');
      tz.setLocalLocation(tz.getLocation('Europe/Warsaw'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Asked for when the user turns reminders on, not at start.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }();

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<void> schedule(List<Reminder> reminders) async {
    if (_scheduled != null && listEquals(_scheduled, reminders)) return;
    await _init();
    await _plugin.cancelAllPendingNotifications();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        S.reminderChannel,
        channelDescription: S.reminderChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime.from(r.time, tz.local),
        notificationDetails: details,
        // Inexact: needs no "alarms & reminders" permission; a few minutes
        // late is fine for a meal reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    _scheduled = List.of(reminders);
  }
}
