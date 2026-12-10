import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/sounds.dart';
import 'reminder_planner.dart';
import 'time_zone.dart';

/// An Android notification channel for reminders. A channel's sound is fixed
/// once Android creates it, so each reminder sound gets its own channel.
class ReminderChannel {
  const ReminderChannel(this.id, this.name, this.rawSound);

  final String id;
  final String name;

  /// Raw resource name of the sound; null means the phone's default sound.
  final String? rawSound;
}

ReminderChannel reminderChannelFor(AppSound? sound) => sound == null
    ? const ReminderChannel('reminders', 'Drink reminders', null)
    : ReminderChannel('reminders_${sound.storageName}',
        'Drink reminders (${sound.displayName})', sound.storageName);

final allReminderChannelIds = [
  reminderChannelFor(null).id,
  for (final s in AppSound.values) reminderChannelFor(s).id,
];

abstract class ReminderScheduler {
  /// Asks the OS for notification permission; true if granted.
  Future<bool> requestPermission();

  /// Cancels previously scheduled reminders and schedules [plan], played with
  /// [sound] (null: the phone's default notification sound).
  Future<void> apply(List<PlannedReminder> plan, {AppSound? sound});
}

class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> apply(List<PlannedReminder> plan, {AppSound? sound}) async {}
}

/// Local, on-device reminders via flutter_local_notifications. Inexact
/// alarms only (no exact-alarm permission); the plugin's boot receiver
/// restores them after a reboot.
class LocalNotificationsScheduler implements ReminderScheduler {
  LocalNotificationsScheduler._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static NotificationDetails _details(ReminderChannel c) => NotificationDetails(
        android: AndroidNotificationDetails(
          c.id,
          c.name,
          channelDescription: 'Reminders to drink water',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: c.rawSound == null
              ? null
              : RawResourceAndroidNotificationSound(c.rawSound),
        ),
        iOS: const DarwinNotificationDetails(),
      );

  static Future<LocalNotificationsScheduler> init() async {
    tzdata.initializeTimeZones();
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    return LocalNotificationsScheduler._(plugin);
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> apply(List<PlannedReminder> plan, {AppSound? sound}) async {
    final channel = reminderChannelFor(sound);
    await _deleteChannelsExcept(channel.id);
    await syncLocalTimeZone(
        () async => (await FlutterTimezone.getLocalTimezone()).identifier,
        currentOffset: DateTime.now().timeZoneOffset);
    await _plugin.cancelAll();
    for (final r in plan) {
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime.from(r.firstFireLocal, tz.local),
        notificationDetails: _details(channel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        title: 'Time for some water',
        body: 'Tap + to log a drink.',
      );
    }
  }

  /// Leaves only the channel in use in Android's settings.
  Future<void> _deleteChannelsExcept(String keep) async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final id in allReminderChannelIds) {
      if (id == keep) continue;
      try {
        await android.deleteNotificationChannel(channelId: id);
      } catch (_) {}
    }
  }
}
