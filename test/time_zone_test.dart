// The phone's time zone must be found, or reminders and the name of the day
// are hours off. Many East African phones report "link" zone names.
import 'package:asmaulhusna/src/time/time_zone.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(loadTimeZoneData);

  for (final id in [
    'Africa/Addis_Ababa',
    'Africa/Mogadishu',
    'Africa/Nairobi',
    'Africa/Dar_es_Salaam',
    'Africa/Kampala',
    'Africa/Djibouti',
    'Asia/Riyadh',
    'Europe/London',
  ]) {
    test('$id is found', () {
      final loc = resolveTimeZone(id, fallbackOffset: Duration.zero);
      expect(loc.name, id);
    });
  }

  test('East Africa is UTC+3', () {
    final loc = resolveTimeZone('Africa/Addis_Ababa', fallbackOffset: Duration.zero);
    final t = tz.TZDateTime.utc(2026, 12, 3, 7);
    expect(tz.TZDateTime.from(t, loc).hour, 10);
  });

  test('an unknown name keeps the phone offset, not UTC', () {
    final loc = resolveTimeZone('Mars/Olympus', fallbackOffset: const Duration(hours: 3));
    final t = tz.TZDateTime.utc(2026, 12, 3, 7);
    expect(tz.TZDateTime.from(t, loc).hour, 10);
  });
}
