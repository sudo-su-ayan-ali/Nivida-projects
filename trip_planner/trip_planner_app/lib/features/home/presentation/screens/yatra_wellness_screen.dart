import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/wellness_reminder.dart';
import '../../../../core/services/wellness_reminder_service.dart';
import '../../../../core/services/wellness_service.dart';
import '../widgets/wellness_reminders_section.dart';

class YatraWellnessScreen extends StatefulWidget {
  const YatraWellnessScreen({super.key});

  @override
  State<YatraWellnessScreen> createState() => _YatraWellnessScreenState();
}

class _YatraWellnessScreenState extends State<YatraWellnessScreen> {
  static const _stepsGoal = 8000;
  static const _waterGoal = 8;
  static const _logKey = 'yatra_wellness_log_v1';

  int _steps = 0;
  int _water = 0;
  int _streak = 0;
  bool _autoStepsActive = false;
  bool _waterNotifEnabled = false;
  bool _stepNotifEnabled = false;
  NotificationHealthStatus? _healthStatus;
  StreamSubscription<int>? _stepSub;
  Map<String, Map<String, int>> _history = {};
  List<WellnessReminder> _reminders = [];

  final WellnessReminderService _reminderSvc = WellnessReminderService.instance;

  String get _todayKey => WellnessReminder.dateKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _loadData();
    _initServices();
  }

  Future<void> _initServices() async {
    final pedometerSvc = WellnessService.instance;
    await pedometerSvc.initialize();
    await _reminderSvc.initialize();
    final waterEnabled = await _reminderSvc.isWaterReminderEnabled();
    final stepEnabled = await _reminderSvc.isStepReminderEnabled();
    final health = await _reminderSvc.getHealthStatus();
    if (!mounted) return;
    setState(() {
      _autoStepsActive = pedometerSvc.sensorAvailable;
      _waterNotifEnabled = waterEnabled;
      _stepNotifEnabled = stepEnabled;
      _healthStatus = health;
    });
    unawaited(_stepSub?.cancel());
    _stepSub = pedometerSvc.dailyStepsStream.listen((autoSteps) {
      if (!mounted) return;
      if (autoSteps > _steps || !_autoStepsActive) {
        setState(() {
          _autoStepsActive = true;
          _steps = autoSteps > _steps ? autoSteps : _steps;
        });
        _saveToday();
      }
    });
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawLog = prefs.getString(_logKey);

    final loadedHistory = <String, Map<String, int>>{};
    if (rawLog != null && rawLog.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLog) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          final m = Map<String, dynamic>.from(v as Map);
          loadedHistory[k] = {
            'steps': (m['steps'] as num?)?.toInt() ?? 0,
            'water': (m['water'] as num?)?.toInt() ?? 0,
          };
        });
      } catch (_) {}
    }

    final today = loadedHistory[_todayKey] ?? {'steps': 0, 'water': 0};
    final loadedReminders = await _reminderSvc.loadReminders();

    if (!mounted) return;
    setState(() {
      _history = loadedHistory;
      _steps = today['steps'] ?? 0;
      _water = today['water'] ?? 0;
      _reminders = loadedReminders;
      _streak = _calculateStreak(loadedHistory);
    });
  }

  int _calculateStreak(Map<String, Map<String, int>> log) {
    var count = 0;
    final now = DateTime.now();
    for (var i = 0; i < 30; i++) {
      final d = now.subtract(Duration(days: i));
      final k = WellnessReminder.dateKey(d);
      final entry = log[k];
      if (entry != null &&
          ((entry['steps'] ?? 0) >= 1000 || (entry['water'] ?? 0) >= 2)) {
        count++;
      } else if (i > 0) {
        break;
      }
    }
    return count;
  }

  Future<void> _saveToday() async {
    _history[_todayKey] = {'steps': _steps, 'water': _water};
    final nextStreak = _calculateStreak(_history);
    if (mounted) setState(() => _streak = nextStreak);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_logKey, jsonEncode(_history));
  }

  Future<void> _refreshHealth() async {
    final health = await _reminderSvc.getHealthStatus();
    if (!mounted) return;
    setState(() => _healthStatus = health);
  }

  void _showSnack(String message, {int seconds = 3}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: Duration(seconds: seconds),
        ),
      );
  }

  Future<void> _saveAndSyncReminders(
    List<WellnessReminder> nextList, {
    bool showFeedback = true,
  }) async {
    setState(() => _reminders = nextList);
    final result = await _reminderSvc.saveAndSyncReminders(nextList);
    await _refreshHealth();
    if (showFeedback) {
      _showSnack(result.message);
    }
  }

  Future<void> _openAddOrEditReminder({WellnessReminder? existing}) async {
    final saved = await showWellnessReminderSheet(
      context: context,
      existing: existing,
      nextId: _reminderSvc.nextAvailableId(_reminders),
    );
    if (saved == null || !mounted) return;

    final nextList = existing == null
        ? [..._reminders, saved]
        : _reminders.map((r) => r.id == existing.id ? saved : r).toList();
    await _saveAndSyncReminders(nextList);
  }

  Future<void> _openMaps(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  List<({String label, String fullDate, int steps, int water})> _last14Days() {
    final now = DateTime.now();
    const weekLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return List.generate(14, (i) {
      final d = now.subtract(Duration(days: 13 - i));
      final k = WellnessReminder.dateKey(d);
      final entry = _history[k];
      return (
        label: '${d.day}\n${weekLetters[d.weekday - 1]}',
        fullDate: k,
        steps: entry?['steps'] ?? 0,
        water: entry?['water'] ?? 0,
      );
    });
  }

  @override
  void dispose() {
    _stepSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = _last14Days();
    final distanceKm = (_steps * 0.00076).toStringAsFixed(1);
    final calories = (_steps * 0.04).round();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      appBar: AppBar(
        backgroundColor: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Yatra Wellness',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkSlate,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.saffronPrimary.withAlpha(22),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              _streak > 0 ? '🔥 $_streak-day streak' : 'Daily Goal',
              style: const TextStyle(
                color: AppColors.saffronPrimary,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.saffronPrimary,
        foregroundColor: Colors.white,
        onPressed: () => _openAddOrEditReminder(),
        icon: const Icon(Icons.alarm_add_rounded),
        label: const Text('Add Reminder'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          // Today's Quick Stats Row
          Row(
            children: [
              _MiniStatCard(
                icon: Icons.directions_walk_rounded,
                color: AppColors.saffronPrimary,
                label: 'Steps',
                value: '$_steps',
                sub: _autoStepsActive ? 'Auto sensor' : 'of $_stepsGoal',
              ),
              const SizedBox(width: 10),
              _MiniStatCard(
                icon: Icons.route_rounded,
                color: AppColors.satvikGreen,
                label: 'Distance',
                value: '$distanceKm km',
                sub: '~$calories kcal',
              ),
              const SizedBox(width: 10),
              _MiniStatCard(
                icon: Icons.water_drop_rounded,
                color: AppColors.peacockTeal,
                label: 'Water',
                value: '$_water / $_waterGoal',
                sub: 'glasses',
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Live Today Controls
          _SectionCard(
            title: 'Today\'s Progress',
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.directions_walk_rounded,
                      color: AppColors.saffronPrimary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Walking Goal',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (_autoStepsActive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.satvikGreen.withAlpha(24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Auto-counting',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.satvikGreen,
                          ),
                        ),
                      )
                    else
                      TextButton(
                        onPressed: () {
                          setState(
                            () => _steps = (_steps + 500).clamp(0, 30000),
                          );
                          _saveToday();
                        },
                        child: const Text('+500 steps'),
                      ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_steps / _stepsGoal).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.saffronPrimary.withAlpha(30),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.saffronPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.water_drop_rounded,
                      color: AppColors.peacockTeal,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Water Intake',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton.outlined(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() => _water = (_water - 1).clamp(0, 20));
                        _saveToday();
                      },
                      icon: const Icon(Icons.remove, size: 16),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.peacockTeal,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() => _water = (_water + 1).clamp(0, 20));
                        _saveToday();
                      },
                      icon: const Icon(Icons.add, size: 16, color: Colors.white),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_water / _waterGoal).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.peacockTeal.withAlpha(30),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.peacockTeal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Recreated Background Notifications Section
          BackgroundNotificationsCard(
            health: _healthStatus,
            waterEnabled: _waterNotifEnabled,
            stepEnabled: _stepNotifEnabled,
            onWaterChanged: (val) async {
              setState(() => _waterNotifEnabled = val);
              final res = await _reminderSvc.setWaterRemindersEnabled(val);
              await _refreshHealth();
              _showSnack(res.message);
            },
            onStepChanged: (val) async {
              setState(() => _stepNotifEnabled = val);
              final res =
                  await _reminderSvc.setStepGoalReminderEnabled(val, _stepsGoal);
              await _refreshHealth();
              _showSnack(res.message);
            },
            onRequestNotifications: () async {
              await _reminderSvc.requestNotificationPermission();
              await _refreshHealth();
            },
            onRequestExactAlarms: () async {
              await _reminderSvc.requestExactAlarmsPermission();
              await _refreshHealth();
            },
            onTestInstant: () async {
              final msg = await _reminderSvc.sendInstantTestNotification();
              _showSnack(msg, seconds: 4);
            },
            onTestAlarm: () async {
              final msg =
                  await _reminderSvc.scheduleTestAlarm(const Duration(seconds: 10));
              await _refreshHealth();
              _showSnack(msg, seconds: 4);
            },
            onResyncAll: () async {
              final res =
                  await _reminderSvc.restoreAllAlarms(stepsGoal: _stepsGoal);
              await _refreshHealth();
              _showSnack(res.message, seconds: 4);
            },
          ),
          const SizedBox(height: 14),

          // Recreated Medicine & Rest Reminders Section
          PersonalRemindersCard(
            reminders: _reminders,
            onAdd: () => _openAddOrEditReminder(),
            onEdit: (rem) => _openAddOrEditReminder(existing: rem),
            onDelete: (rem) async {
              final nextList =
                  _reminders.where((item) => item.id != rem.id).toList();
              await _saveAndSyncReminders(nextList);
            },
            onToggleEnabled: (rem, enabled) async {
              final nextList = _reminders
                  .map(
                    (item) => item.id == rem.id
                        ? item.copyWith(enabled: enabled)
                        : item,
                  )
                  .toList();
              await _saveAndSyncReminders(nextList);
            },
            onToggleDoneToday: (rem) async {
              final today = _todayKey;
              final currentlyDone = rem.isCompletedOn(DateTime.now());
              final nextList = _reminders
                  .map(
                    (item) => item.id == rem.id
                        ? item.copyWith(
                            completedDate: currentlyDone ? null : today,
                            clearCompletedDate: currentlyDone,
                          )
                        : item,
                  )
                  .toList();
              await _saveAndSyncReminders(nextList, showFeedback: false);
              _showSnack(
                currentlyDone
                    ? 'Marked "${rem.title}" as pending.'
                    : 'Marked "${rem.title}" done for today.',
              );
            },
          ),
          const SizedBox(height: 14),

          // 14-Day Steps History
          _SectionCard(
            title: 'Steps History (14 Days)',
            subtitle: 'Goal: $_stepsGoal steps / day',
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: days.map((d) {
                  final ratio = (d.steps / _stepsGoal).clamp(0.05, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          d.steps >= 1000
                              ? '${(d.steps / 1000).toStringAsFixed(1)}k'
                              : '${d.steps}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.subtleGrey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 22,
                          height: 92 * ratio,
                          decoration: BoxDecoration(
                            color: d.steps >= _stepsGoal
                                ? AppColors.satvikGreen
                                : AppColors.saffronPrimary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          d.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkSlate,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 14-Day Water History
          _SectionCard(
            title: 'Water History (14 Days)',
            subtitle: 'Goal: $_waterGoal glasses / day',
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: days.map((d) {
                  final ratio = (d.water / _waterGoal).clamp(0.05, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${d.water}g',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.peacockTeal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 22,
                          height: 76 * ratio,
                          decoration: BoxDecoration(
                            color: d.water >= _waterGoal
                                ? AppColors.satvikGreen
                                : AppColors.peacockTeal,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          d.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkSlate,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Nearby Pilgrim Essentials
          _SectionCard(
            title: 'Nearby Pilgrim Essentials',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.local_pharmacy_outlined, size: 16),
                  label: const Text('Pharmacy'),
                  onPressed: () => _openMaps('pharmacy near me'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.local_hospital_outlined, size: 16),
                  label: const Text('Clinic / Hospital'),
                  onPressed: () => _openMaps('hospital clinic near me'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.water_drop_outlined, size: 16),
                  label: const Text('Drinking Water'),
                  onPressed: () => _openMaps('drinking water station near me'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;

  const _MiniStatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.stoneBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.darkSlate,
              ),
            ),
            Text(
              '$label • $sub',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.subtleGrey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkSlate,
                  ),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.subtleGrey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
