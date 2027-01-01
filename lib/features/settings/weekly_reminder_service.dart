import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../core/theme/ditchy_colors.dart';
import '../onboarding/onboarding_providers.dart';

const String _kWeeklyReminderKey = 'ditchy_weekly_reminder_enabled';

/// Result returned when the user explicitly toggles the weekly reminder ON.
enum ReminderPermissionOutcome { scheduled, permissionDenied, unsupported }

/// Abstraction for Ditchy's strictly opt-in weekly local sweep reminder.
///
/// Notification permission is NEVER requested at startup — only when the user
/// toggles the weekly reminder ON inside Settings.
abstract class WeeklyReminderService {
  Future<ReminderPermissionOutcome> requestPermissionAndScheduleWeekly();
  Future<void> cancelWeeklyReminder();
}

/// Production `flutter_local_notifications` implementation for Android & iOS.
class LocalNotificationsWeeklyReminderService implements WeeklyReminderService {
  LocalNotificationsWeeklyReminderService([
    FlutterLocalNotificationsPlugin? plugin,
  ]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int weeklySweepNotificationId = 7001;
  static const String _channelId = 'ditchy_weekly_sweep';
  static const String _channelName = 'Weekly Sweep Reminder';
  static const String _channelDescription =
      'Optional weekly reminder to review expired screenshots.';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }
    tz_data.initializeTimeZones();

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_ditchy'),
      // Strictly disable automatic permission prompts on iOS init.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: initSettings);
    _initialized = true;
  }

  @override
  Future<ReminderPermissionOutcome> requestPermissionAndScheduleWeekly() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return ReminderPermissionOutcome.unsupported;
    }

    try {
      await _ensureInitialized();

      var granted = true;
      if (Platform.isAndroid) {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        granted = await androidImpl?.requestNotificationsPermission() ?? true;
      } else if (Platform.isIOS) {
        final iosImpl = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        granted =
            await iosImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }

      if (!granted) {
        return ReminderPermissionOutcome.permissionDenied;
      }

      final nextSundayTenAm = _nextWeeklyReminderSlot(
        tz.TZDateTime.now(tz.local),
      );
      await _plugin.zonedSchedule(
        id: weeklySweepNotificationId,
        title: 'Time for a quick screenshot sweep',
        body: 'Review expired screenshots in Ditchy — 100% offline.',
        scheduledDate: nextSundayTenAm,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            icon: 'ic_stat_ditchy',
            color: DitchyColors.coral,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );

      return ReminderPermissionOutcome.scheduled;
    } on MissingPluginException {
      return ReminderPermissionOutcome.unsupported;
    } on PlatformException {
      return ReminderPermissionOutcome.permissionDenied;
    }
  }

  @override
  Future<void> cancelWeeklyReminder() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: weeklySweepNotificationId);
    } on MissingPluginException {
      // Safe no-op in non-mobile test environments.
    }
  }

  tz.TZDateTime _nextWeeklyReminderSlot(tz.TZDateTime now) {
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      10,
      0,
    );
    while (scheduled.weekday != DateTime.sunday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

final weeklyReminderServiceProvider = Provider<WeeklyReminderService>((ref) {
  return LocalNotificationsWeeklyReminderService();
});

/// Persisted toggle state for Ditchy's opt-in weekly sweep reminder.
class WeeklyReminderNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getBool(_kWeeklyReminderKey) ?? false;
  }

  /// Enables or disables the weekly reminder.
  ///
  /// Requests OS notification permission **only** when [enabled] is `true`.
  Future<ReminderPermissionOutcome> setEnabled(bool enabled) async {
    final service = ref.read(weeklyReminderServiceProvider);
    final prefs = ref.read(sharedPreferencesProvider);

    if (!enabled) {
      await service.cancelWeeklyReminder();
      state = false;
      if (prefs != null) {
        await prefs.setBool(_kWeeklyReminderKey, false);
      }
      return ReminderPermissionOutcome.scheduled;
    }

    final outcome = await service.requestPermissionAndScheduleWeekly();
    if (outcome == ReminderPermissionOutcome.scheduled) {
      state = true;
      if (prefs != null) {
        await prefs.setBool(_kWeeklyReminderKey, true);
      }
    } else {
      state = false;
      if (prefs != null) {
        await prefs.setBool(_kWeeklyReminderKey, false);
      }
    }
    return outcome;
  }
}

final weeklyReminderEnabledProvider =
    NotifierProvider<WeeklyReminderNotifier, bool>(WeeklyReminderNotifier.new);
