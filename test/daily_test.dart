import 'package:asmaulhusna/src/daily/name_of_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('nameOfDayId', () {
    test('1 Jan 2026 is name 1, then one more each day', () {
      expect(nameOfDayId(DateTime(2026, 1, 1)), 1);
      expect(nameOfDayId(DateTime(2026, 1, 2)), 2);
      expect(nameOfDayId(DateTime(2026, 4, 9)), 99); // day 98 after the start
      expect(nameOfDayId(DateTime(2026, 4, 10)), 1); // wraps after 99
    });

    test('dates before the start still give 1..99', () {
      expect(nameOfDayId(DateTime(2025, 12, 31)), 99);
      expect(nameOfDayId(DateTime(2000, 1, 1)), inInclusiveRange(1, 99));
    });

    test('only the date counts, not the time', () {
      expect(nameOfDayId(DateTime(2026, 12, 3)), nameOfDayId(DateTime(2026, 12, 3, 23, 59, 59)));
      expect(nameOfDayId(DateTime.utc(2026, 12, 3, 1)), nameOfDayId(DateTime(2026, 12, 3, 22)));
    });

    test('every next day is the next name, for 6 years (leap years, summer time)', () {
      var day = DateTime(2025, 1, 1);
      var prev = nameOfDayId(day);
      for (var i = 0; i < 6 * 366; i++) {
        day = DateTime(day.year, day.month, day.day + 1);
        final id = nameOfDayId(day);
        expect(id, prev % 99 + 1, reason: '$day');
        prev = id;
      }
    });

    test('the known test date', () {
      expect(nameOfDayId(DateTime(2026, 12, 3, 10)), 40);
    });
  });

  group('DailyController', () {
    testWidgets('changes at midnight and tells listeners', (tester) async {
      var now = DateTime(2026, 12, 3, 23, 59);
      final c = DailyController(now: () => now);
      addTearDown(c.dispose);
      var told = 0;
      c.addListener(() => told++);
      expect(c.todayId, 40);

      now = DateTime(2026, 12, 4, 0, 0, 2);
      await tester.pump(const Duration(minutes: 1, seconds: 2));
      expect(c.todayId, 41);
      expect(told, 1);
    });

    testWidgets('refresh (app back in front) picks up a new day', (tester) async {
      var now = DateTime(2026, 12, 3, 10);
      final c = DailyController(now: () => now);
      addTearDown(c.dispose);
      now = DateTime(2026, 12, 5, 9);
      c.refresh();
      expect(c.todayId, 42);
    });
  });
}
