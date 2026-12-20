import 'package:flutter/material.dart';

enum WellnessReminderCategory {
  medicine('Medicine', Icons.medication_rounded, Color(0xFFD32F2F)),
  rest('Rest', Icons.self_improvement_rounded, Color(0xFF7B1FA2)),
  hydration('Hydration', Icons.water_drop_rounded, Color(0xFF00838F)),
  activity('Activity', Icons.directions_walk_rounded, Color(0xFFE65100));

  final String label;
  final IconData icon;
  final Color color;

  const WellnessReminderCategory(this.label, this.icon, this.color);

  static WellnessReminderCategory fromName(String? value) {
    for (final cat in values) {
      if (cat.name == value) return cat;
    }
    return WellnessReminderCategory.medicine;
  }
}

/// Typed daily reminder model shared by Yatra Wellness screen, dashboard card,
/// and [WellnessReminderService].
class WellnessReminder {
  final int id;
  final String title;
  final WellnessReminderCategory category;
  final int hour;
  final int minute;
  final bool enabled;
  final String? completedDate;

  const WellnessReminder({
    required this.id,
    required this.title,
    required this.category,
    required this.hour,
    required this.minute,
    this.enabled = true,
    this.completedDate,
  });

  static String dateKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  bool isCompletedOn(DateTime now) => completedDate == dateKey(now);

  String get formattedTime {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final hStr = h12.toString().padLeft(2, '0');
    final mStr = minute.toString().padLeft(2, '0');
    return '$hStr:$mStr $period';
  }

  /// Next wall-clock occurrence of this daily reminder relative to [now].
  DateTime nextTriggerTime(DateTime now) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    if (today.isAfter(now)) return today;
    return today.add(const Duration(days: 1));
  }

  String nextFireLabel(DateTime now) {
    final next = nextTriggerTime(now);
    return (next.year == now.year &&
            next.month == now.month &&
            next.day == now.day)
        ? 'Today'
        : 'Tomorrow';
  }

  WellnessReminder copyWith({
    int? id,
    String? title,
    WellnessReminderCategory? category,
    int? hour,
    int? minute,
    bool? enabled,
    String? completedDate,
    bool clearCompletedDate = false,
  }) {
    return WellnessReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
      completedDate:
          clearCompletedDate ? null : (completedDate ?? this.completedDate),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'hour': hour,
      'minute': minute,
      'enabled': enabled,
      'completedDate': completedDate,
    };
  }

  factory WellnessReminder.fromJson(Map<String, dynamic> json) {
    return WellnessReminder(
      id: (json['id'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String?)?.trim() ?? 'Reminder',
      category: WellnessReminderCategory.fromName(json['category'] as String?),
      hour: ((json['hour'] as num?)?.toInt() ?? 8).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: (json['enabled'] as bool?) ?? true,
      completedDate: json['completedDate'] as String?,
    );
  }

  /// Migrates legacy `yatra_wellness_meds_v1` entries cleanly.
  static WellnessReminder? fromLegacyMap(
    Map<String, dynamic> legacy, {
    required int assignedId,
    required DateTime now,
  }) {
    final title = (legacy['title'] as String?)?.trim();
    if (title == null || title.isEmpty) return null;
    final parsed = parseHourMinute((legacy['time'] as String?) ?? '08:00 AM');
    final hour = parsed?.$1 ?? 8;
    final minute = parsed?.$2 ?? 0;
    final wasDone = (legacy['done'] as bool?) ?? false;
    final lower = title.toLowerCase();
    WellnessReminderCategory category = WellnessReminderCategory.medicine;
    if (lower.contains('water') || lower.contains('hydrat')) {
      category = WellnessReminderCategory.hydration;
    } else if (lower.contains('rest') ||
        lower.contains('break') ||
        lower.contains('sleep')) {
      category = WellnessReminderCategory.rest;
    } else if (lower.contains('walk') || lower.contains('step')) {
      category = WellnessReminderCategory.activity;
    }

    return WellnessReminder(
      id: assignedId,
      title: title,
      category: category,
      hour: hour,
      minute: minute,
      enabled: !wasDone,
      completedDate: wasDone ? dateKey(now) : null,
    );
  }

  /// Parses 12-hour (`08:30 PM`, `8:30 a.m.`, `8:30\u202FPM`) or 24-hour
  /// (`20:30`) time strings into `(hour24, minute)`. Returns `null` if invalid.
  static (int, int)? parseHourMinute(String input) {
    final normalized = input
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u202F', ' ')
        .toUpperCase()
        .replaceAll('A.M.', 'AM')
        .replaceAll('P.M.', 'PM')
        .trim();
    final match =
        RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(normalized);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1)!) ?? -1;
    final minute = int.tryParse(match.group(2)!) ?? -1;
    if (minute < 0 || minute > 59) return null;
    final period = match.group(3);
    if (period == 'PM') {
      if (hour < 1 || hour > 12) return null;
      if (hour < 12) hour += 12;
    } else if (period == 'AM') {
      if (hour < 1 || hour > 12) return null;
      if (hour == 12) hour = 0;
    }
    if (hour < 0 || hour > 23) return null;
    return (hour, minute);
  }
}
