import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

/// Reminders for points that have a date on them.
///
/// Entirely on the device: no server, no billing, and it keeps working
/// with the app closed and the phone offline. It cannot tell you that
/// somebody *else* added something — that needs push — but the thing
/// people actually miss is their own list.
class ReminderService {
  ReminderService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _channelId = 'wisp.reminders';

  /// How long before the moment itself to say something. An all-day
  /// point has no time, so it is announced the evening before instead.
  static const lead = Duration(hours: 1);
  static const allDayHour = 19;

  Future<void> start() async {
    if (_ready || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));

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
      _ready = true;
    } catch (error) {
      // A phone that will not schedule is not a reason to fail to open.
      debugPrint('wisp: reminders unavailable: $error');
    }
  }

  /// Asked for the first time a reminder would actually be set, rather
  /// than on launch: a permission prompt before anybody has made a list
  /// is a prompt nobody can answer sensibly.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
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
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// When the reminder for [point] should fire, or null when it wants
  /// none — no date, already done, or the moment has passed.
  static DateTime? dueAt(Point point, {DateTime? now}) {
    final at = point.localDateTime;
    if (at == null || point.done) return null;

    final when = point.allDay
        ? DateTime(at.year, at.month, at.day, allDayHour).subtract(
            const Duration(days: 1),
          )
        : at.subtract(lead);

    return when.isAfter(now ?? DateTime.now()) ? when : null;
  }

  /// A stable id per point, so rescheduling replaces the old reminder
  /// rather than leaving two. Android ids are 32-bit signed.
  static int idFor(String pointId) {
    var hash = 0;
    for (final unit in pointId.codeUnits) {
      hash = (hash * 31 + unit) & 0x3FFFFFFF;
    }
    return hash;
  }

  Future<void> schedule(Point point, {required String groupName}) async {
    if (!_ready) return;
    await cancel(point.id);

    final when = dueAt(point);
    if (when == null) return;

    try {
      await _plugin.zonedSchedule(
        id: idFor(point.id),
        title: point.title,
        body: point.allDay
            ? 'Tomorrow · $groupName'
            : 'In an hour · $groupName',
        scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Reminders',
            channelDescription: 'Points with a date on them',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact on purpose: exact alarms need a separate permission
        // on Android 13+ that a list app has no business asking for.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '${point.groupId}/${point.id}',
      );
    } catch (error) {
      debugPrint('wisp: could not schedule ${point.id}: $error');
    }
  }

  Future<void> cancel(String pointId) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: idFor(pointId));
    } catch (_) {
      // Cancelling something that was never scheduled is not an error.
    }
  }

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
