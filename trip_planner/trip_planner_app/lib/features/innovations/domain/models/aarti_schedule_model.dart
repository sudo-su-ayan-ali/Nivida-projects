import 'package:flutter/foundation.dart';

enum RitualType {
  manglaAarti('Mangla Aarti', 'Dawn auspicious opening aarti'),
  shringarAarti('Shringar Aarti', 'Morning adornment darshan'),
  rajbhog('Rajbhog', 'Noon sacred feast offering (Doors Closed)'),
  sandhyaAarti('Sandhya Aarti', 'Evening lamp offering ceremony'),
  shayanAarti('Shayan Aarti', 'Night repose ceremony (Final Darshan)');

  final String title;
  final String description;
  const RitualType(this.title, this.description);
}

@immutable
class AartiScheduleItem {
  final String templeId;
  final String templeName;
  final String operatingTown; // 'mount_abu' or 'ambaji'
  final RitualType ritualType;
  final int hour; // 24-hour format
  final int minute;
  final bool isDoorsClosed; // e.g. During Rajbhog curtains close for 1 hr
  final int durationMinutes;

  const AartiScheduleItem({
    required this.templeId,
    required this.templeName,
    required this.operatingTown,
    required this.ritualType,
    required this.hour,
    required this.minute,
    this.isDoorsClosed = false,
    this.durationMinutes = 45,
  });

  /// TimeOfDay string formatted as '07:30 AM' or '07:00 PM'
  String get formattedTime {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final displayMinute = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMinute $period';
  }

  /// Calculates target DateTime for the ritual for today
  DateTime get todayDateTime {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  /// Computes remaining duration from current time. If already passed today, schedules for tomorrow.
  Duration get timeRemaining {
    final now = DateTime.now();
    var target = todayDateTime;
    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target.difference(now);
  }
}
