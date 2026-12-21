import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/strings.dart';
import '../domain/reminder_schedule.dart';
import 'reminder_actions.dart';

/// Shows [Reminder]s as local notifications.
abstract interface class ReminderService {
  /// Asks for the notification permission; true when granted.
  Future<bool> requestPermission();

  /// Replaces all scheduled reminders with [reminders] (nothing happens
  /// when they are the same as last time).
  Future<void> schedule(List<Reminder> reminders);

  /// Notification buttons tapped while the app runs, after their
  /// [ReminderAction] was carried out by the handler given to the service.
  Stream<ReminderAction> get actions;
}

/// Carries out a notification button tapped while the app runs.
typedef ReminderActionHandler = Future<void> Function(
  ReminderAction action,
  String date,
);

/// [ReminderService] on flutter_local_notifications. Reminders are one-off
/// notifications (not repeating ones), so each can carry that day's plan;
/// the app schedules the next days again whenever it starts.
///
/// Water and creatine reminders have buttons ("+250 ml", "Wzięta") that work
/// without opening the app. Android mirrors notifications with their
/// buttons to a paired watch (Wear OS, Galaxy Watch, bands through their
/// apps); iOS does the same on Apple Watch.
class LocalReminderService implements ReminderService {
  LocalReminderService({required this.onAction});

  /// Carries out buttons tapped while the app runs.
  final ReminderActionHandler onAction;
  final _plugin = FlutterLocalNotificationsPlugin();
  final _actions = StreamController<ReminderAction>.broadcast();
  Future<void>? _ready;
  List<Reminder>? _scheduled;

  static const _channelId = 'reminders';

  @override
  Stream<ReminderAction> get actions => _actions.stream;

  Future<void> _handle(NotificationResponse response) async {
    final parsed = parseReminderResponse(response);
    if (parsed == null) return;
    try {
      await onAction(parsed.$1, parsed.$2);
      _actions.add(parsed.$1);
    } catch (e) {
      debugPrint('Notification action failed: $e');
    }
  }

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
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Asked for when the user turns reminders on, not at start.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            for (final action in ReminderAction.values)
              DarwinNotificationCategory(
                action.name,
                actions: [
                  DarwinNotificationAction.plain(
                    action.name,
                    _actionLabel(action),
                  ),
                ],
              ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: _handle,
      onDidReceiveBackgroundNotificationResponse: onReminderActionInBackground,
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
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        payload: r.date,
        scheduledDate: tz.TZDateTime.from(r.time, tz.local),
        notificationDetails: _details(r.action),
        // Inexact: needs no "alarms & reminders" permission; a few minutes
        // late is fine for a meal reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    _scheduled = List.of(reminders);
  }

  static String _actionLabel(ReminderAction action) => switch (action) {
    ReminderAction.addWater => S.waterAction,
    ReminderAction.takeCreatine => S.creatineAction,
  };

  static NotificationDetails _details(ReminderAction? action) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          S.reminderChannel,
          channelDescription: S.reminderChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          category: AndroidNotificationCategory.reminder,
          actions: [
            if (action != null)
              AndroidNotificationAction(action.name, _actionLabel(action)),
          ],
        ),
        iOS: DarwinNotificationDetails(categoryIdentifier: action?.name),
      );
}
