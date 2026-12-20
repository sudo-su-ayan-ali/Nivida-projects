import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/wellness_reminder.dart';
import 'wellness_reminder_service.dart';

/// Handles hardware step auto-counting for Yatra Wellness and delegates all
/// scheduled notifications / medicine & rest alarms to [WellnessReminderService].
///
/// Safe on web/desktop/emulators without step sensors: falls back gracefully
/// instead of throwing.
class WellnessService {
  WellnessService._();
  static final WellnessService instance = WellnessService._();

  static const _baselineDateKey = 'wellness_step_baseline_date_v1';
  static const _baselineValueKey = 'wellness_step_baseline_value_v1';

  final StreamController<int> _stepController =
      StreamController<int>.broadcast();

  StreamSubscription<StepCount>? _pedometerSub;
  Future<void>? _initFuture;
  bool _initialized = false;
  bool _sensorAvailable = false;

  bool get sensorAvailable => _sensorAvailable;
  Stream<int> get dailyStepsStream => _stepController.stream;

  String get _todayKey => WellnessReminder.dateKey(DateTime.now());

  Future<void> initialize() {
    if (_initialized) return Future.value();
    _initFuture ??= _doInitialize().catchError((Object e) {
      debugPrint('WellnessService init error: $e');
      _initFuture = null;
    });
    return _initFuture!;
  }

  Future<void> _doInitialize() async {
    _initialized = true;
    await WellnessReminderService.instance.initialize();
    _startPedometer();
  }

  void _startPedometer() {
    if (kIsWeb) return;
    try {
      _pedometerSub?.cancel();
      _pedometerSub = Pedometer.stepCountStream.listen(
        (event) async {
          _sensorAvailable = true;
          final todaySteps = await _computeTodaySteps(event.steps);
          if (!_stepController.isClosed) {
            _stepController.add(todaySteps);
          }
        },
        onError: (Object err) {
          _sensorAvailable = false;
          debugPrint('Pedometer unavailable: $err');
        },
        cancelOnError: false,
      );
    } catch (e) {
      _sensorAvailable = false;
      debugPrint('Pedometer init skipped: $e');
    }
  }

  /// Hardware pedometer reports cumulative steps since last device boot.
  /// We store a per-day baseline so today's count resets cleanly at midnight.
  Future<int> _computeTodaySteps(int rawBootSteps) async {
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_baselineDateKey);
    var baseline = prefs.getInt(_baselineValueKey);

    if (savedDate != _todayKey || baseline == null || rawBootSteps < baseline) {
      baseline = rawBootSteps;
      await prefs.setString(_baselineDateKey, _todayKey);
      await prefs.setInt(_baselineValueKey, baseline);
    }

    return (rawBootSteps - baseline).clamp(0, 100000);
  }

  /// Backwards-compatible wrapper for existing callers/tests.
  @visibleForTesting
  static (int, int)? parseHourMinute(String input) =>
      WellnessReminder.parseHourMinute(input);

  void dispose() {
    _pedometerSub?.cancel();
  }
}
