import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_opens.dart';
import 'push_service.dart';

/// Polite opt-in for push. Never asks on the first open, asks once, and the
/// user can change it any time in Settings.
class PushController extends ChangeNotifier {
  PushController({required SharedPreferences prefs, required this._service})
    : _prefs = prefs,
      _optedIn = prefs.getBool(optInEntry) ?? false,
      _asked = prefs.getBool(askedEntry) ?? false;

  static const optInEntry = 'push.optin.v1';
  static const askedEntry = 'push.asked.v1';
  static const opensEntry = AppOpens.prefsEntry;

  /// Ask from this app open onwards (so never on the very first open).
  static const askFromOpen = 2;

  final SharedPreferences _prefs;
  final PushService _service;
  bool _optedIn;
  bool _asked;
  int _opens = 0;

  bool get available => _service.available;
  bool get optedIn => _optedIn;
  bool get shouldAsk => available && !_asked && !_optedIn && _opens >= askFromOpen;

  /// Call once per app start, after [AppOpens.increment].
  Future<void> onAppStart() async {
    _opens = AppOpens.count(_prefs);
    if (_optedIn && available) await _service.setSubscribed(true);
    notifyListeners();
  }

  /// "Yes, please". Returns true when push is now on.
  Future<bool> accept() async {
    await _markAsked();
    return setOptIn(true);
  }

  /// "Not now": we do not ask again (Settings still has the switch).
  Future<void> decline() => _markAsked();

  Future<bool> setOptIn(bool on) async {
    if (!available) return false;
    if (on && !await _askPermission()) return false;
    _optedIn = on;
    await _prefs.setBool(optInEntry, on);
    notifyListeners();
    await _service.setSubscribed(on);
    return true;
  }

  /// A failing request (Play busy, no services) counts as "not allowed".
  Future<bool> _askPermission() async {
    try {
      return await _service.requestPermission();
    } catch (e) {
      debugPrint('Push permission request failed: $e');
      return false;
    }
  }

  Future<void> _markAsked() async {
    _asked = true;
    await _prefs.setBool(askedEntry, true);
    notifyListeners();
  }
}
