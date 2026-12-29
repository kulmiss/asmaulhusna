import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The ONLY events the app may send, and the only fields each may carry.
/// Values are small numbers or a word from a fixed list. No names typed by
/// the user, no email, no account, no advertising id: nothing personal.
const Map<String, Set<String>> allowedEvents = {
  'name_open': {'name_id'},
  'favourite': {'name_id', 'on'},
  'learn_mark': {'name_id', 'learned_count'},
  'quiz_complete': {'score', 'total'},
  'tasbih_goal': {'name_id', 'goal'},
  'reminder': {'on'},
  'push_optin': {'on'},
  'theme': {'mode'},
  'update_prompt': {'kind'},
  'review_prompt': {'reason'},
};

/// Screens we count (no other screen names are sent).
const Set<String> allowedScreens = {
  'names',
  'name_detail',
  'learn',
  'quiz',
  'favourites',
  'settings',
  'tasbih',
};

final _word = RegExp(r'^[a-z_]{1,20}$');

/// Checks an event against the allow-list. Returns null when it may be sent,
/// otherwise the reason it is blocked.
String? blockReason(String name, Map<String, Object> params) {
  final allowed = allowedEvents[name];
  if (allowed == null) return 'unknown event "$name"';
  for (final e in params.entries) {
    if (!allowed.contains(e.key)) return 'field "${e.key}" not allowed on "$name"';
    final v = e.value;
    final ok = (v is int && v >= 0 && v <= 100000) || (v is String && _word.hasMatch(v));
    if (!ok) return 'value of "${e.key}" must be a small number or a fixed word';
  }
  return null;
}

/// Anonymous usage statistics and crash reports. The user can turn both off
/// in Settings. When Firebase is not set up, [available] is false and every
/// call does nothing.
abstract class Telemetry {
  bool get available;
  void screen(String name);
  void event(String name, [Map<String, Object> params = const {}]);
  Future<void> recordError(Object error, StackTrace? stack, {bool fatal = false});
  Future<void> setCollectionEnabled(bool on);
}

class NoTelemetry implements Telemetry {
  const NoTelemetry();
  @override
  bool get available => false;
  @override
  void screen(String name) {}
  @override
  void event(String name, [Map<String, Object> params = const {}]) {}
  @override
  Future<void> recordError(Object error, StackTrace? stack, {bool fatal = false}) async {}
  @override
  Future<void> setCollectionEnabled(bool on) async {}
}

class FirebaseTelemetry implements Telemetry {
  FirebaseTelemetry._(this._analytics, this._crashlytics);

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  /// Call only after Firebase started. [enabled] is the user's choice.
  static Future<FirebaseTelemetry> create({required bool enabled}) async {
    final t = FirebaseTelemetry._(FirebaseAnalytics.instance, FirebaseCrashlytics.instance);
    // No ads: never store ad data or use it for personalisation.
    await t._analytics.setConsent(
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
      analyticsStorageConsentGranted: enabled,
    );
    await t.setCollectionEnabled(enabled);
    return t;
  }

  @override
  bool get available => true;

  @override
  void screen(String name) {
    if (!allowedScreens.contains(name)) {
      assert(false, 'screen "$name" is not in allowedScreens');
      return;
    }
    unawaited(_analytics.logScreenView(screenName: name, screenClass: name));
  }

  @override
  void event(String name, [Map<String, Object> params = const {}]) {
    final reason = blockReason(name, params);
    if (reason != null) {
      assert(false, 'Blocked analytics event: $reason');
      return;
    }
    unawaited(_analytics.logEvent(name: name, parameters: params));
  }

  @override
  Future<void> recordError(Object error, StackTrace? stack, {bool fatal = false}) =>
      _crashlytics.recordError(error, stack, fatal: fatal);

  @override
  Future<void> setCollectionEnabled(bool on) async {
    await _analytics.setAnalyticsCollectionEnabled(on);
    await _analytics.setConsent(analyticsStorageConsentGranted: on);
    await _crashlytics.setCrashlyticsCollectionEnabled(on);
  }
}

/// Starts analytics and crash reports. If that fails (for example no Play
/// services), the app goes on without them instead of failing to start.
Future<Telemetry> createTelemetrySafely(Future<Telemetry> Function() create) async {
  try {
    return await create();
  } catch (e) {
    debugPrint('Analytics not started, going on without it: $e');
    return const NoTelemetry();
  }
}

/// The user's choice (on by default), saved, applied to [Telemetry].
class TelemetryController extends ChangeNotifier {
  TelemetryController(this._prefs, this.telemetry);

  static const prefsEntry = 'privacy.telemetry.v1';

  final SharedPreferences _prefs;
  final Telemetry telemetry;

  bool get available => telemetry.available;
  bool get enabled => _prefs.getBool(prefsEntry) ?? true;

  Future<void> setEnabled(bool on) async {
    if (on == enabled) return;
    await _prefs.setBool(prefsEntry, on);
    notifyListeners();
    await telemetry.setCollectionEnabled(on);
  }

  void screen(String name) {
    if (enabled) telemetry.screen(name);
  }

  void event(String name, [Map<String, Object> params = const {}]) {
    if (enabled) telemetry.event(name, params);
  }
}
