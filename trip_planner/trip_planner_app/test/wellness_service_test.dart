import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/core/services/wellness_service.dart';

void main() {
  group('WellnessService.parseHourMinute', () {
    test('parses standard 12-hour AM/PM formats', () {
      expect(WellnessService.parseHourMinute('08:00 AM'), (8, 0));
      expect(WellnessService.parseHourMinute('2:35 pm'), (14, 35));
      expect(WellnessService.parseHourMinute('12:00 AM'), (0, 0));
      expect(WellnessService.parseHourMinute('12:30 PM'), (12, 30));
    });

    test('parses narrow no-break space and dotted meridiem formats', () {
      expect(WellnessService.parseHourMinute('8:15\u202FPM'), (20, 15));
      expect(WellnessService.parseHourMinute('09:05\u00A0a.m.'), (9, 5));
      expect(WellnessService.parseHourMinute('07:45 p.m.'), (19, 45));
    });

    test('parses 24-hour format', () {
      expect(WellnessService.parseHourMinute('00:15'), (0, 15));
      expect(WellnessService.parseHourMinute('19:00'), (19, 0));
      expect(WellnessService.parseHourMinute('23:59'), (23, 59));
    });

    test('rejects invalid times and non-time strings', () {
      expect(WellnessService.parseHourMinute('Daily'), isNull);
      expect(WellnessService.parseHourMinute('25:00'), isNull);
      expect(WellnessService.parseHourMinute('13:00 PM'), isNull);
      expect(WellnessService.parseHourMinute('00:30 AM'), isNull);
      expect(WellnessService.parseHourMinute('08:60 AM'), isNull);
      expect(WellnessService.parseHourMinute(''), isNull);
    });
  });
}
