import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Loads every time zone name, including "link" names such as
/// Africa/Addis_Ababa and Africa/Mogadishu (same clock as Africa/Nairobi).
/// The smaller data set leaves those out, and the app would fall back to UTC.
void loadTimeZoneData() => tz_data.initializeTimeZones();

/// The location for the phone's time zone name.
///
/// If the name is unknown, the phone's current offset is used, so reminders
/// still come at the right local time (just without future daylight-saving
/// changes). Never silently UTC.
tz.Location resolveTimeZone(String id, {required Duration fallbackOffset}) {
  try {
    return tz.getLocation(id);
  } on tz.LocationNotFoundException {
    final h = fallbackOffset.inMinutes ~/ 60, m = fallbackOffset.inMinutes.abs() % 60;
    final sign = fallbackOffset.isNegative ? '-' : '+';
    final label = 'UTC$sign${h.abs().toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    return tz.Location(label, [tz.minTime], [0], [
      tz.TimeZone(fallbackOffset, isDst: false, abbreviation: label),
    ]);
  }
}
