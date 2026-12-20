import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/wellness_reminder.dart';
import '../../../../core/services/wellness_reminder_service.dart';
import '../../../../core/services/wellness_service.dart';
import 'wellness_reminders_section.dart';

/// Light-themed Yatra Wellness dashboard card matching the Bharat Yatra design system:
/// - Persistent daily Steps & Water tracking (`SharedPreferences`)
/// - Streak badge & 7-day trend sheet
/// - Hydration / travel tip strip
/// - Medicine & Rest reminders sheet
/// - One-tap nearby Pharmacy / Clinic / Drinking Water (Google Maps)
/// - 2-minute guided breathing (Pranayama) timer
class YatraWellnessCard extends StatefulWidget {
  const YatraWellnessCard({super.key});

  @override
  State<YatraWellnessCard> createState() => _YatraWellnessCardState();
}

class _YatraWellnessCardState extends State<YatraWellnessCard> {
  static const _stepsGoal = 8000;
  static const _waterGoal = 8;
  static const _logKey = 'yatra_wellness_log_v1';

  int _steps = 0;
  int _water = 0;
  int _streak = 0;
  bool _autoStepsActive = false;
  bool _waterNotifEnabled = false;
  bool _stepNotifEnabled = false;
  StreamSubscription<int>? _stepSub;
  Map<String, Map<String, int>> _history = {};
  List<WellnessReminder> _reminders = [];
  final WellnessReminderService _reminderSvc = WellnessReminderService.instance;

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _initWellnessService();
  }

  Future<void> _initWellnessService() async {
    final svc = WellnessService.instance;
    await svc.initialize();
    await _reminderSvc.initialize();
    final waterEnabled = await _reminderSvc.isWaterReminderEnabled();
    final stepEnabled = await _reminderSvc.isStepReminderEnabled();
    if (!mounted) return;
    setState(() {
      _autoStepsActive = svc.sensorAvailable;
      _waterNotifEnabled = waterEnabled;
      _stepNotifEnabled = stepEnabled;
    });
    unawaited(_stepSub?.cancel());
    _stepSub = svc.dailyStepsStream.listen((autoSteps) {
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

  @override
  void dispose() {
    _stepSub?.cancel();
    super.dispose();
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
      final k =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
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
    setState(() => _streak = nextStreak);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_logKey, jsonEncode(_history));
  }

  Future<void> _saveReminders(
    List<WellnessReminder> nextList, {
    bool showFeedback = true,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _reminders = nextList);
    final result = await _reminderSvc.saveAndSyncReminders(nextList);
    if (showFeedback && mounted) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(result.message),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _openNearbyEssentials(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showRemindersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF7F5F0),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Wellness Reminders',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkSlate,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/wellness');
                    },
                    child: const Text('Full Screen'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PersonalRemindersCard(
                reminders: _reminders,
                onAdd: () async {
                  final saved = await showWellnessReminderSheet(
                    context: ctx,
                    nextId: _reminderSvc.nextAvailableId(_reminders),
                  );
                  if (saved == null) return;
                  final nextList = [..._reminders, saved];
                  setSheet(() => _reminders = nextList);
                  await _saveReminders(nextList);
                },
                onEdit: (rem) async {
                  final saved = await showWellnessReminderSheet(
                    context: ctx,
                    existing: rem,
                    nextId: rem.id,
                  );
                  if (saved == null) return;
                  final nextList = _reminders
                      .map((r) => r.id == rem.id ? saved : r)
                      .toList();
                  setSheet(() => _reminders = nextList);
                  await _saveReminders(nextList);
                },
                onDelete: (rem) async {
                  final nextList =
                      _reminders.where((r) => r.id != rem.id).toList();
                  setSheet(() => _reminders = nextList);
                  await _saveReminders(nextList);
                },
                onToggleEnabled: (rem, enabled) async {
                  final nextList = _reminders
                      .map(
                        (r) =>
                            r.id == rem.id ? r.copyWith(enabled: enabled) : r,
                      )
                      .toList();
                  setSheet(() => _reminders = nextList);
                  await _saveReminders(nextList);
                },
                onToggleDoneToday: (rem) async {
                  final today = WellnessReminder.dateKey(DateTime.now());
                  final done = rem.isCompletedOn(DateTime.now());
                  final nextList = _reminders
                      .map(
                        (r) => r.id == rem.id
                            ? r.copyWith(
                                completedDate: done ? null : today,
                                clearCompletedDate: done,
                              )
                            : r,
                      )
                      .toList();
                  setSheet(() => _reminders = nextList);
                  await _saveReminders(nextList, showFeedback: false);
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                activeThumbColor: AppColors.peacockTeal,
                title: const Text(
                  'Water intake alerts',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  '9 AM, 12 PM, 3 PM, 6 PM & 8 PM daily',
                  style: TextStyle(fontSize: 11.5),
                ),
                value: _waterNotifEnabled,
                onChanged: (val) async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  setSheet(() => _waterNotifEnabled = val);
                  setState(() => _waterNotifEnabled = val);
                  final res = await _reminderSvc.setWaterRemindersEnabled(val);
                  if (!mounted) return;
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text(res.message),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                },
              ),
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                activeThumbColor: AppColors.saffronPrimary,
                title: const Text(
                  'Daily step goal check-in',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Evening check-in at 7:00 PM',
                  style: TextStyle(fontSize: 11.5),
                ),
                value: _stepNotifEnabled,
                onChanged: (val) async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  setSheet(() => _stepNotifEnabled = val);
                  setState(() => _stepNotifEnabled = val);
                  final res = await _reminderSvc.setStepGoalReminderEnabled(
                    val,
                    _stepsGoal,
                  );
                  if (!mounted) return;
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text(res.message),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBreathingDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => const _BreathingTimerDialog(),
    );
  }

  void _showTrendSheet() {
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      final k =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final label = ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1];
      final entry = _history[k];
      return (label, entry?['steps'] ?? 0, entry?['water'] ?? 0);
    });

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '7-Day Yatra Wellness Trend',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkSlate,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.satvikGreen.withAlpha(22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$_streak day streak',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.satvikGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((d) {
                final stepRatio = (d.$2 / _stepsGoal).clamp(0.05, 1.0);
                return Column(
                  children: [
                    Container(
                      width: 24,
                      height: 84 * stepRatio,
                      decoration: BoxDecoration(
                        color: d.$2 >= _stepsGoal
                            ? AppColors.satvikGreen
                            : AppColors.saffronPrimary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      d.$1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    Text(
                      '${d.$3}g',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.peacockTeal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            const Text(
              'Bars show daily steps vs 8,000 goal. Labels below show water glasses.',
              style: TextStyle(fontSize: 11.5, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalBonus = (_steps >= _stepsGoal && _water >= _waterGoal)
        ? 'Goal Complete! +10 Wellness pts'
        : 'Tip: Drink extra water during warm temple hours.';

    return InkWell(
      onTap: () => context.push('/wellness'),
      borderRadius: BorderRadius.circular(20),
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stoneBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkSlate.withAlpha(12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.satvikGreen.withAlpha(24),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.satvikGreen,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Yatra Wellness • Today',
                  style: TextStyle(
                    color: AppColors.darkSlate,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.saffronPrimary.withAlpha(22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _streak > 0 ? '🔥 $_streak-day streak' : 'Daily Goal',
                  style: const TextStyle(
                    color: AppColors.saffronPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Steps & Water
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.templeStoneSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.stoneBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.directions_walk_rounded,
                            color: AppColors.saffronPrimary,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Steps',
                            style: TextStyle(
                              color: AppColors.darkSlate,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (_autoStepsActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.satvikGreen.withAlpha(24),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Auto',
                                style: TextStyle(
                                  color: AppColors.satvikGreen,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: () {
                                setState(() =>
                                    _steps = (_steps + 500).clamp(0, 30000));
                                _saveToday();
                              },
                              child: const Text(
                                '+500',
                                style: TextStyle(
                                  color: AppColors.saffronPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_steps / $_stepsGoal',
                        style: const TextStyle(
                          color: AppColors.darkSlate,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (_steps / _stepsGoal).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: AppColors.saffronPrimary.withAlpha(32),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.saffronPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.templeStoneSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.stoneBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.water_drop_rounded,
                            color: AppColors.peacockTeal,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Water',
                            style: TextStyle(
                              color: AppColors.darkSlate,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              setState(() => _water = (_water + 1).clamp(0, 20));
                              _saveToday();
                            },
                            child: const Text(
                              '+1',
                              style: TextStyle(
                                color: AppColors.peacockTeal,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$_water / $_waterGoal glasses',
                        style: const TextStyle(
                          color: AppColors.darkSlate,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (_water / _waterGoal).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: AppColors.peacockTeal.withAlpha(32),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.peacockTeal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Hydration / Goal Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.peacockTeal.withAlpha(18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.wb_sunny_outlined,
                  size: 15,
                  color: AppColors.peacockTeal,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    goalBonus,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkSlate,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Quick Wellness Actions
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionPill(
                icon: Icons.medication_outlined,
                label: 'Reminders',
                onTap: _showRemindersSheet,
              ),
              _ActionPill(
                icon: Icons.local_pharmacy_outlined,
                label: 'Pharmacy',
                onTap: () => _openNearbyEssentials('pharmacy clinic near me'),
              ),
              _ActionPill(
                icon: Icons.self_improvement_rounded,
                label: '2-Min Breathe',
                onTap: _showBreathingDialog,
              ),
              _ActionPill(
                icon: Icons.bar_chart_rounded,
                label: '7-Day Trend',
                onTap: _showTrendSheet,
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.templeStoneSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.stoneBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.saffronPrimary),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.darkSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreathingTimerDialog extends StatefulWidget {
  const _BreathingTimerDialog();

  @override
  State<_BreathingTimerDialog> createState() => _BreathingTimerDialogState();
}

class _BreathingTimerDialogState extends State<_BreathingTimerDialog> {
  Timer? _timer;
  int _remaining = 120;
  bool _running = false;

  String get _phase {
    final cycle = (120 - _remaining) % 12;
    if (cycle < 4) return 'Inhale slowly';
    if (cycle < 8) return 'Hold gently';
    return 'Exhale calmly';
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_remaining <= 1) {
        t.cancel();
        setState(() {
          _remaining = 0;
          _running = false;
        });
      } else {
        setState(() => _remaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_remaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_remaining % 60).toString().padLeft(2, '0');
    return AlertDialog(
      backgroundColor: AppColors.pureWhite,
      title: const Text(
        '2-Min Guided Breathing',
        style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.darkSlate),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.peacockTeal.withAlpha(24),
              border: Border.all(color: AppColors.peacockTeal, width: 2.5),
            ),
            alignment: Alignment.center,
            child: Text(
              '$mins:$secs',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.peacockTeal,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _running ? _phase : 'Take a calm break during your journey',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.darkSlate,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.saffronPrimary,
            foregroundColor: Colors.white,
          ),
          onPressed: _toggle,
          child: Text(_running ? 'Pause' : 'Start'),
        ),
      ],
    );
  }
}
