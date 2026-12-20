import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/wellness_reminder.dart';

/// Snapshot of OS-level notification and alarm readiness shown in the UI.
class NotificationHealthStatus {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final int pendingAlarmCount;
  final String timezoneName;
  final String alarmChannelId;

  const NotificationHealthStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
    required this.pendingAlarmCount,
    required this.timezoneName,
    required this.alarmChannelId,
  });

  bool get isHealthy => notificationsEnabled && exactAlarmsAllowed;
}

/// Structured result returned after scheduling or syncing reminders.
class ScheduleSyncResult {
  final int scheduledCount;
  final int failedCount;
  final String mode;
  final String message;

  const ScheduleSyncResult({
    required this.scheduledCount,
    required this.failedCount,
    required this.mode,
    required this.message,
  });

  bool get ok => failedCount == 0;
}

/// Dedicated background notification & alarm engine for Yatra Wellness.
///
/// Uses fresh Android notification channels (`*_v3`) so OEM ROMs do not reuse
/// stale channel importance settings, memoizes initialization to prevent race
/// conditions, and persists typed [WellnessReminder] items with automatic
/// migration from the legacy `yatra_wellness_meds_v1` key.
class WellnessReminderService {
  WellnessReminderService._();
  static final WellnessReminderService instance = WellnessReminderService._();

  static const _remindersKey = 'yatra_wellness_reminders_v3';
  static const _legacyMedsKey = 'yatra_wellness_meds_v1';
  static const _waterNotifKey = 'wellness_water_notif_enabled_v1';
  static const _stepNotifKey = 'wellness_step_notif_enabled_v1';

  // Fixed non-overlapping notification ID ranges.
  static const _waterBaseId = 7100; // 7100..7104
  static const _stepGoalNotifId = 7200;
  static const _reminderBaseId = 7300; // 7301..7399
  static const _testInstantId = 7999;
  static const _testAlarmId = 7998;
  static const _maxReminderSlots = 60;

  static const alarmChannelId = 'yatra_wellness_alarms_v3';
  static const _alarmChannelName = 'Yatra Wellness Alarms';
  static const _alarmChannelDesc =
      'High-priority medicine, rest, and personal wellness alarms.';

  static const hydrationChannelId = 'yatra_wellness_hydration_v3';
  static const _hydrationChannelName = 'Yatra Hydration & Steps';
  static const _hydrationChannelDesc =
      'Daily reminders for water intake and walking step goals.';

  static const _waterHours = [9, 12, 15, 18, 20];

  static const _alarmAndroidDetails = AndroidNotificationDetails(
    alarmChannelId,
    _alarmChannelName,
    channelDescription: _alarmChannelDesc,
    importance: Importance.max,
    priority: Priority.max,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
    category: AndroidNotificationCategory.alarm,
    audioAttributesUsage: AudioAttributesUsage.alarm,
    ticker: 'Yatra Wellness Alarm',
    channelShowBadge: true,
    autoCancel: true,
  );

  static const _hydrationAndroidDetails = AndroidNotificationDetails(
    hydrationChannelId,
    _hydrationChannelName,
    channelDescription: _hydrationChannelDesc,
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    visibility: NotificationVisibility.public,
    category: AndroidNotificationCategory.reminder,
    ticker: 'Yatra Wellness Reminder',
    channelShowBadge: true,
    autoCancel: true,
  );

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initFuture;
  bool _ready = false;

  Future<void> initialize() {
    if (_ready) return Future.value();
    _initFuture ??= _doInitialize().catchError((Object e) {
      debugPrint('WellnessReminderService init error: $e');
      _initFuture = null;
    });
    return _initFuture!;
  }

  Future<void> _doInitialize() async {
    if (kIsWeb) {
      _ready = true;
      return;
    }

    tz.initializeTimeZones();
    _configureLocalTimezone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _notifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    final androidImpl = _androidPlugin;
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          alarmChannelId,
          _alarmChannelName,
          description: _alarmChannelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          hydrationChannelId,
          _hydrationChannelName,
          description: _hydrationChannelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidImpl.requestNotificationsPermission();
      final canExact = await androidImpl.canScheduleExactNotifications();
      if (canExact == false) {
        await androidImpl.requestExactAlarmsPermission();
      }
    }

    _ready = true;
    unawaited(restoreAllAlarms());
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  void _configureLocalTimezone() {
    try {
      final offset = DateTime.now().timeZoneOffset;
      if (offset.inMinutes == 330) {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
        return;
      }
      final offsetMs = offset.inMilliseconds;
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offsetMs) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (e) {
      debugPrint('Timezone config failed: $e');
    }
  }

  /// Returns current OS permission & alarm status for diagnostics.
  Future<NotificationHealthStatus> getHealthStatus() async {
    if (kIsWeb) {
      return const NotificationHealthStatus(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
        pendingAlarmCount: 0,
        timezoneName: 'Web',
        alarmChannelId: alarmChannelId,
      );
    }
    await initialize();
    final androidImpl = _androidPlugin;
    final notifEnabled = androidImpl == null
        ? true
        : (await androidImpl.areNotificationsEnabled()) ?? true;
    final exactAllowed = androidImpl == null
        ? true
        : (await androidImpl.canScheduleExactNotifications()) ?? false;
    final pending = await getPendingReminders();
    return NotificationHealthStatus(
      notificationsEnabled: notifEnabled,
      exactAlarmsAllowed: exactAllowed,
      pendingAlarmCount: pending.length,
      timezoneName: tz.local.name,
      alarmChannelId: alarmChannelId,
    );
  }

  Future<bool> requestNotificationPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final androidImpl = _androidPlugin;
    if (androidImpl == null) return true;
    final granted = await androidImpl.requestNotificationsPermission();
    return granted ?? (await androidImpl.areNotificationsEnabled()) ?? false;
  }

  Future<bool> requestExactAlarmsPermission() async {
    if (kIsWeb) return false;
    await initialize();
    final androidImpl = _androidPlugin;
    if (androidImpl == null) return true;
    final already = (await androidImpl.canScheduleExactNotifications()) ?? false;
    if (already) return true;
    await androidImpl.requestExactAlarmsPermission();
    return (await androidImpl.canScheduleExactNotifications()) ?? false;
  }

  Future<List<PendingNotificationRequest>> getPendingReminders() async {
    if (kIsWeb) return const [];
    await initialize();
    try {
      return await _notifications.pendingNotificationRequests();
    } catch (e) {
      debugPrint('pendingNotificationRequests failed: $e');
      return const [];
    }
  }

  Future<bool> isWaterReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_waterNotifKey) ?? false;
  }

  Future<bool> isStepReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_stepNotifKey) ?? false;
  }

  /// Loads typed reminders from storage, automatically migrating any legacy
  /// `yatra_wellness_meds_v1` entries on first read.
  Future<List<WellnessReminder>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final rawV3 = prefs.getString(_remindersKey);
    if (rawV3 != null && rawV3.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawV3) as List<dynamic>;
        return decoded
            .map(
              (item) => WellnessReminder.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList()
          ..sort(_compareByTime);
      } catch (e) {
        debugPrint('Failed decoding v3 reminders: $e');
      }
    }

    // Migrate legacy v1 records if present.
    final rawLegacy = prefs.getString(_legacyMedsKey);
    if (rawLegacy != null && rawLegacy.isNotEmpty) {
      try {
        final list = jsonDecode(rawLegacy) as List<dynamic>;
        final now = DateTime.now();
        final migrated = <WellnessReminder>[];
        var nextId = 1;
        for (final item in list) {
          final rem = WellnessReminder.fromLegacyMap(
            Map<String, dynamic>.from(item as Map),
            assignedId: nextId,
            now: now,
          );
          if (rem != null) {
            migrated.add(rem);
            nextId++;
          }
        }
        migrated.sort(_compareByTime);
        await prefs.setString(
          _remindersKey,
          jsonEncode(migrated.map((e) => e.toJson()).toList()),
        );
        return migrated;
      } catch (e) {
        debugPrint('Legacy reminder migration failed: $e');
      }
    }

    return [];
  }

  int nextAvailableId(List<WellnessReminder> existing) {
    final used = existing.map((e) => e.id).toSet();
    for (var i = 1; i <= _maxReminderSlots; i++) {
      if (!used.contains(i)) return i;
    }
    return existing.length + 1;
  }

  Future<ScheduleSyncResult> saveAndSyncReminders(
    List<WellnessReminder> reminders,
  ) async {
    final sorted = [...reminders]..sort(_compareByTime);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _remindersKey,
      jsonEncode(sorted.map((e) => e.toJson()).toList()),
    );
    if (kIsWeb) {
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'web',
        message: 'Saved locally. Background alarms require Android/iOS.',
      );
    }
    return _syncPersonalReminderAlarms(sorted);
  }

  Future<ScheduleSyncResult> _syncPersonalReminderAlarms(
    List<WellnessReminder> reminders,
  ) async {
    await initialize();

    // Clear all personal reminder slots before scheduling the latest list.
    for (var i = 1; i <= _maxReminderSlots; i++) {
      await _notifications.cancel(_reminderBaseId + i);
    }

    var scheduledCount = 0;
    var failedCount = 0;
    String lastMode = 'none';
    String? lastError;

    for (final rem in reminders) {
      if (!rem.enabled) continue;
      final res = await _scheduleDaily(
        id: _reminderBaseId + rem.id,
        title: '${rem.category.label}: ${rem.title}',
        body: 'Scheduled for ${rem.formattedTime} — Yatra Wellness reminder.',
        hour: rem.hour,
        minute: rem.minute,
        details: const NotificationDetails(
          android: _alarmAndroidDetails,
          iOS: DarwinNotificationDetails(),
        ),
      );
      if (res.scheduled != null) {
        scheduledCount++;
        lastMode = res.mode;
      } else {
        failedCount++;
        lastError = res.error;
      }
    }

    if (scheduledCount == 0 && failedCount == 0) {
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'none',
        message: 'No active personal alarms.',
      );
    }
    if (failedCount > 0 && scheduledCount == 0) {
      return ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: failedCount,
        mode: 'none',
        message: 'Could not schedule alarms: ${lastError ?? 'unknown error'}',
      );
    }
    return ScheduleSyncResult(
      scheduledCount: scheduledCount,
      failedCount: failedCount,
      mode: lastMode,
      message:
          '$scheduledCount alarm${scheduledCount == 1 ? '' : 's'} active ($lastMode)${failedCount > 0 ? ', $failedCount failed' : ''}.',
    );
  }

  Future<ScheduleSyncResult> setWaterRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_waterNotifKey, enabled);
    if (kIsWeb) {
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'web',
        message: 'Water reminders are not supported on web.',
      );
    }
    await initialize();
    if (!enabled) {
      for (var i = 0; i < _waterHours.length; i++) {
        await _notifications.cancel(_waterBaseId + i);
      }
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'none',
        message: 'Water intake alerts turned off.',
      );
    }
    return _scheduleWaterAlarms();
  }

  Future<ScheduleSyncResult> _scheduleWaterAlarms() async {
    var scheduledCount = 0;
    var failedCount = 0;
    String mode = 'none';
    String? lastError;

    for (var i = 0; i < _waterHours.length; i++) {
      final res = await _scheduleDaily(
        id: _waterBaseId + i,
        title: 'Time to Hydrate',
        body: 'Drink a glass of water to stay fresh during your yatra.',
        hour: _waterHours[i],
        minute: 0,
        details: const NotificationDetails(
          android: _hydrationAndroidDetails,
          iOS: DarwinNotificationDetails(),
        ),
      );
      if (res.scheduled != null) {
        scheduledCount++;
        mode = res.mode;
      } else {
        failedCount++;
        lastError = res.error;
      }
    }

    if (scheduledCount == 0) {
      return ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: failedCount,
        mode: 'none',
        message: 'Water alarms failed: ${lastError ?? 'unknown error'}',
      );
    }
    return ScheduleSyncResult(
      scheduledCount: scheduledCount,
      failedCount: failedCount,
      mode: mode,
      message: '$scheduledCount water alerts active ($mode).',
    );
  }

  Future<ScheduleSyncResult> setStepGoalReminderEnabled(
    bool enabled,
    int stepsGoal,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_stepNotifKey, enabled);
    if (kIsWeb) {
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'web',
        message: 'Step reminders are not supported on web.',
      );
    }
    await initialize();
    if (!enabled) {
      await _notifications.cancel(_stepGoalNotifId);
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'none',
        message: 'Daily step check-in turned off.',
      );
    }
    return _scheduleStepGoalAlarm(stepsGoal);
  }

  Future<ScheduleSyncResult> _scheduleStepGoalAlarm(int stepsGoal) async {
    final res = await _scheduleDaily(
      id: _stepGoalNotifId,
      title: 'Daily Steps Check-In',
      body: 'Open Yatra Wellness to check your progress toward $stepsGoal steps.',
      hour: 19,
      minute: 0,
      details: const NotificationDetails(
        android: _hydrationAndroidDetails,
        iOS: DarwinNotificationDetails(),
      ),
    );
    if (res.scheduled == null) {
      return ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 1,
        mode: 'none',
        message: 'Step reminder failed: ${res.error ?? 'unknown error'}',
      );
    }
    final dayLabel =
        res.scheduled!.day == DateTime.now().day ? 'today' : 'tomorrow';
    return ScheduleSyncResult(
      scheduledCount: 1,
      failedCount: 0,
      mode: res.mode,
      message: 'Step check-in set for 7:00 PM ($dayLabel, ${res.mode}).',
    );
  }

  /// Re-registers every enabled alarm (water, step goal, medicine/rest) with
  /// the OS `AlarmManager`. Safe to run on startup or via the "Re-sync All" button.
  Future<ScheduleSyncResult> restoreAllAlarms({int stepsGoal = 8000}) async {
    if (kIsWeb) {
      return const ScheduleSyncResult(
        scheduledCount: 0,
        failedCount: 0,
        mode: 'web',
        message: 'Alarms are not supported on web.',
      );
    }
    await initialize();
    var totalScheduled = 0;
    var totalFailed = 0;
    String mode = 'none';

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_waterNotifKey) ?? false) {
      final w = await _scheduleWaterAlarms();
      totalScheduled += w.scheduledCount;
      totalFailed += w.failedCount;
      if (w.mode != 'none') mode = w.mode;
    }
    if (prefs.getBool(_stepNotifKey) ?? false) {
      final s = await _scheduleStepGoalAlarm(stepsGoal);
      totalScheduled += s.scheduledCount;
      totalFailed += s.failedCount;
      if (s.mode != 'none') mode = s.mode;
    }
    final reminders = await loadReminders();
    final r = await _syncPersonalReminderAlarms(reminders);
    totalScheduled += r.scheduledCount;
    totalFailed += r.failedCount;
    if (r.mode != 'none') mode = r.mode;

    return ScheduleSyncResult(
      scheduledCount: totalScheduled,
      failedCount: totalFailed,
      mode: mode,
      message: totalScheduled == 0 && totalFailed == 0
          ? 'No active reminders to sync.'
          : 'Synced $totalScheduled alarm${totalScheduled == 1 ? '' : 's'} ($mode)${totalFailed > 0 ? ', $totalFailed failed' : ''}.',
    );
  }

  Future<String> sendInstantTestNotification() async {
    if (kIsWeb) return 'Notifications are not supported on web.';
    try {
      await initialize();
      final androidImpl = _androidPlugin;
      final enabled = await androidImpl?.areNotificationsEnabled();
      if (enabled == false) {
        final granted = await androidImpl?.requestNotificationsPermission();
        if (granted == false) {
          return 'Blocked: Enable Notifications for Bharat Yatra in Android Settings.';
        }
      }
      await _notifications.show(
        _testInstantId,
        'Yatra Wellness Alarm Test',
        'Notifications are active! Channel: $alarmChannelId.',
        const NotificationDetails(
          android: _alarmAndroidDetails,
          iOS: DarwinNotificationDetails(),
        ),
      );
      return 'Test notification posted to $alarmChannelId.';
    } catch (e) {
      return 'Notification error: $e';
    }
  }

  Future<String> scheduleTestAlarm(Duration delay) async {
    if (kIsWeb) return 'Alarms are not supported on web.';
    await initialize();
    final target = tz.TZDateTime.now(tz.local).add(delay);
    final timeLabel =
        '${target.hour.toString().padLeft(2, '0')}:${target.minute.toString().padLeft(2, '0')}:${target.second.toString().padLeft(2, '0')}';
    const details = NotificationDetails(
      android: _alarmAndroidDetails,
      iOS: DarwinNotificationDetails(),
    );

    try {
      await _notifications.zonedSchedule(
        _testAlarmId,
        'Yatra Wellness Scheduled Alarm',
        'Background alarm fired at $timeLabel (${tz.local.name}).',
        target,
        details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return 'Test alarm set for $timeLabel (alarmClock). Lock screen or minimize app!';
    } catch (e1) {
      try {
        await _notifications.zonedSchedule(
          _testAlarmId,
          'Yatra Wellness Scheduled Alarm',
          'Background alarm fired at $timeLabel (${tz.local.name}).',
          target,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        return 'Test alarm set for $timeLabel (exact).';
      } catch (e2) {
        return 'Test alarm failed: $e2';
      }
    }
  }

  Future<({DateTime? scheduled, String mode, String? error})> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required NotificationDetails details,
  }) async {
    final nowTz = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      nowTz.year,
      nowTz.month,
      nowTz.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(nowTz)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    final targetLocal = DateTime(
      scheduled.year,
      scheduled.month,
      scheduled.day,
      scheduled.hour,
      scheduled.minute,
    );

    // 1. alarmClock (highest priority; wakes Doze & shows in OS clock stack)
    try {
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return (scheduled: targetLocal, mode: 'alarmClock', error: null);
    } catch (e1) {
      debugPrint('alarmClock failed: $e1');
      // 2. exactAllowWhileIdle
      try {
        await _notifications.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        return (scheduled: targetLocal, mode: 'exact', error: null);
      } catch (e2) {
        debugPrint('exactAllowWhileIdle failed: $e2');
        // 3. inexactAllowWhileIdle fallback
        try {
          await _notifications.zonedSchedule(
            id,
            title,
            body,
            scheduled,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
          return (scheduled: targetLocal, mode: 'inexact', error: null);
        } catch (e3) {
          debugPrint('inexactAllowWhileIdle failed: $e3');
          return (scheduled: null, mode: 'none', error: '$e3');
        }
      }
    }
  }

  static int _compareByTime(WellnessReminder a, WellnessReminder b) {
    final am = a.hour * 60 + a.minute;
    final bm = b.hour * 60 + b.minute;
    if (am != bm) return am.compareTo(bm);
    return a.id.compareTo(b.id);
  }
}
