import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/core/models/wellness_reminder.dart';

void main() {
  group('WellnessReminder', () {
    test('formats 12-hour times accurately', () {
      const midnight = WellnessReminder(
        id: 1,
        title: 'Midnight Med',
        category: WellnessReminderCategory.medicine,
        hour: 0,
        minute: 5,
      );
      const noon = WellnessReminder(
        id: 2,
        title: 'Lunch Med',
        category: WellnessReminderCategory.medicine,
        hour: 12,
        minute: 30,
      );
      const evening = WellnessReminder(
        id: 3,
        title: 'Evening Walk',
        category: WellnessReminderCategory.activity,
        hour: 19,
        minute: 0,
      );

      expect(midnight.formattedTime, '12:05 AM');
      expect(noon.formattedTime, '12:30 PM');
      expect(evening.formattedTime, '07:00 PM');
    });

    test('computes nextTriggerTime and Today/Tomorrow label', () {
      final now = DateTime(2026, 12, 20, 15, 0);
      const laterToday = WellnessReminder(
        id: 1,
        title: 'Evening Rest',
        category: WellnessReminderCategory.rest,
        hour: 18,
        minute: 30,
      );
      const alreadyPassed = WellnessReminder(
        id: 2,
        title: 'Morning Tablet',
        category: WellnessReminderCategory.medicine,
        hour: 8,
        minute: 0,
      );

      expect(laterToday.nextTriggerTime(now), DateTime(2026, 12, 20, 18, 30));
      expect(laterToday.nextFireLabel(now), 'Today');
      expect(alreadyPassed.nextTriggerTime(now), DateTime(2026, 12, 21, 8, 0));
      expect(alreadyPassed.nextFireLabel(now), 'Tomorrow');
    });

    test('resets isCompletedOn automatically on next day', () {
      final day1 = DateTime(2026, 12, 20, 10, 0);
      final day2 = DateTime(2026, 12, 21, 10, 0);
      final rem = WellnessReminder(
        id: 1,
        title: 'BP Tablet',
        category: WellnessReminderCategory.medicine,
        hour: 8,
        minute: 0,
        completedDate: WellnessReminder.dateKey(day1),
      );

      expect(rem.isCompletedOn(day1), isTrue);
      expect(rem.isCompletedOn(day2), isFalse);
    });

    test('migrates legacy yatra_wellness_meds_v1 entries cleanly', () {
      final now = DateTime(2026, 12, 20, 15, 0);
      final rest = WellnessReminder.fromLegacyMap(
        {'title': 'Afternoon Rest Break', 'time': '02:00 PM', 'done': false},
        assignedId: 1,
        now: now,
      );
      final hydration = WellnessReminder.fromLegacyMap(
        {'title': 'Morning Hydration', 'time': '7:30\u202FAM', 'done': true},
        assignedId: 2,
        now: now,
      );
      final empty = WellnessReminder.fromLegacyMap(
        {'title': '   ', 'time': '08:00 AM'},
        assignedId: 3,
        now: now,
      );

      expect(rest, isNotNull);
      expect(rest!.category, WellnessReminderCategory.rest);
      expect(rest.hour, 14);
      expect(rest.minute, 0);
      expect(rest.enabled, isTrue);

      expect(hydration, isNotNull);
      expect(hydration!.category, WellnessReminderCategory.hydration);
      expect(hydration.hour, 7);
      expect(hydration.minute, 30);
      expect(hydration.enabled, isFalse);
      expect(hydration.isCompletedOn(now), isTrue);

      expect(empty, isNull);
    });

    test('round-trips JSON serialization', () {
      const original = WellnessReminder(
        id: 4,
        title: 'Vitamin D',
        category: WellnessReminderCategory.medicine,
        hour: 9,
        minute: 15,
        enabled: true,
        completedDate: '2026-12-20',
      );
      final decoded = WellnessReminder.fromJson(original.toJson());
      expect(decoded.id, original.id);
      expect(decoded.title, original.title);
      expect(decoded.category, original.category);
      expect(decoded.hour, original.hour);
      expect(decoded.minute, original.minute);
      expect(decoded.enabled, original.enabled);
      expect(decoded.completedDate, original.completedDate);
    });
  });
}
