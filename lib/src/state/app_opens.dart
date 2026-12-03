import 'package:shared_preferences/shared_preferences.dart';

/// How many times the app has been opened (used so we never ask anything on
/// the first open).
abstract final class AppOpens {
  static const prefsEntry = 'app.opens.v1';

  static int count(SharedPreferences prefs) => prefs.getInt(prefsEntry) ?? 0;

  /// Call once per app start. Returns the new count.
  static Future<int> increment(SharedPreferences prefs) async {
    final n = count(prefs) + 1;
    await prefs.setInt(prefsEntry, n);
    return n;
  }
}
