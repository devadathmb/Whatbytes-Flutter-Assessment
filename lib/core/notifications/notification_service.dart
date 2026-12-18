import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// `show Task` avoids a clash with flutter_local_notifications' own `Priority`.
import '../../features/tasks/domain/task.dart' show Task;

/// Schedules local reminders 1 hour and 10 minutes before each pending task.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();
  bool _permissionsAsked = false;

  static const _reminders = [
    (slot: 0, before: Duration(hours: 1), title: 'Due in 1 hour'),
    (slot: 1, before: Duration(minutes: 10), title: 'Due in 10 minutes'),
  ];

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'task_due',
      'Task reminders',
      channelDescription: 'Reminders before a task is due',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBanner: true,
    ),
  );

  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  /// Asks once (after sign-in) so the prompt doesn't appear on the login screen.
  Future<void> ensurePermissions() async {
    if (_permissionsAsked) return;
    _permissionsAsked = true;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    if (!(await android?.canScheduleExactNotifications() ?? true)) {
      await android?.requestExactAlarmsPermission();
    }
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
  }

  /// Makes the scheduled notifications match [tasks]. Safe to call often.
  Future<void> sync(List<Task> tasks) {
    _queue = _queue.then((_) => _sync(tasks)).catchError((_) {});
    return _queue;
  }

  Future<void> cancelAll() {
    _queue = _queue.then((_) => _plugin.cancelAll()).catchError((_) {});
    return _queue;
  }

  Future<void> _sync(List<Task> tasks) async {
    final now = DateTime.now();

    final desired =
        <int, ({DateTime at, String title, String body, String sig})>{};
    for (final t in tasks) {
      if (t.isCompleted || t.id.isEmpty) continue;
      for (final r in _reminders) {
        final at = t.dueDate.subtract(r.before);
        if (!at.isAfter(now)) continue;
        desired[_notificationId(t.id, r.slot)] = (
          at: at,
          title: r.title,
          body: t.title,
          sig: '${at.millisecondsSinceEpoch}|${t.title}',
        );
      }
    }

    final pending = await _plugin.pendingNotificationRequests();
    final pendingById = {for (final p in pending) p.id: p};

    for (final p in pending) {
      if (!desired.containsKey(p.id)) await _plugin.cancel(id: p.id);
    }

    final canExact = await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.canScheduleExactNotifications() ??
        true;

    for (final e in desired.entries) {
      if (pendingById[e.key]?.payload == e.value.sig) continue; // unchanged
      await _plugin.zonedSchedule(
        id: e.key,
        title: e.value.title,
        body: e.value.body,
        // One-off notification: an absolute instant, so UTC is fine.
        scheduledDate: tz.TZDateTime.from(e.value.at, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: canExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: e.value.sig,
      );
    }
  }

  /// Stable 31-bit id per (task, reminder slot). String.hashCode isn't
  /// guaranteed stable across runs, so use FNV-1a.
  int _notificationId(String taskId, int slot) {
    var h = 0x811C9DC5;
    for (final u in taskId.codeUnits) {
      h = ((h ^ u) * 0x01000193) & 0xFFFFFFFF;
    }
    return ((h & 0x3FFFFFFF) << 1) | slot;
  }
}