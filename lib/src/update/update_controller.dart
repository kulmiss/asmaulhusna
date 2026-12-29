import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The owner's switch, set in Firebase Remote Config (key `update_mode`).
enum UpdateMode {
  /// Never ask (unless the version is below `min_version_code`).
  off,

  /// Default: offer a flexible update in the background.
  soft,

  /// Everyone must update now (full-screen Play update).
  forced;

  static UpdateMode parse(String s) =>
      UpdateMode.values.firstWhere((m) => m.name == s.trim().toLowerCase(), orElse: () => soft);
}

enum UpdateAction { none, flexible, immediate }

/// What the Play Store says.
typedef PlayUpdateInfo = ({
  bool available,
  bool flexibleAllowed,
  bool immediateAllowed,
  int priority,
});

/// Decides how to update. "Important" means any of: the owner set
/// `update_mode = forced`, this version is below `min_version_code`, or the
/// release was uploaded with in-app update priority 4 or 5.
UpdateAction decideUpdate({
  required PlayUpdateInfo info,
  required UpdateMode mode,
  required int minVersionCode,
  required int currentVersionCode,
}) {
  if (!info.available) return UpdateAction.none;
  final important =
      mode == UpdateMode.forced || currentVersionCode < minVersionCode || info.priority >= 4;
  if (important) {
    if (info.immediateAllowed) return UpdateAction.immediate;
    return info.flexibleAllowed ? UpdateAction.flexible : UpdateAction.none;
  }
  if (mode == UpdateMode.off) return UpdateAction.none;
  return info.flexibleAllowed ? UpdateAction.flexible : UpdateAction.none;
}

/// Google Play in-app updates. Tests use a fake.
abstract class UpdateService {
  /// Null when updates cannot be checked (not installed from Play, offline…).
  Future<PlayUpdateInfo?> check();
  Future<bool> startFlexible();
  Future<void> completeFlexible();
  Future<void> performImmediate();

  /// Fires when a flexible update has finished downloading.
  Stream<void> get downloaded;
}

class PlayUpdateService implements UpdateService {
  @override
  Future<PlayUpdateInfo?> check() async {
    try {
      final i = await InAppUpdate.checkForUpdate();
      return (
        available: i.updateAvailability == UpdateAvailability.updateAvailable,
        flexibleAllowed: i.flexibleUpdateAllowed,
        immediateAllowed: i.immediateUpdateAllowed,
        priority: i.updatePriority,
      );
    } catch (e) {
      debugPrint('In-app update check not possible: $e');
      return null;
    }
  }

  @override
  Future<bool> startFlexible() async =>
      await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success;

  @override
  Future<void> completeFlexible() => InAppUpdate.completeFlexibleUpdate();

  @override
  Future<void> performImmediate() => InAppUpdate.performImmediateUpdate();

  @override
  Stream<void> get downloaded =>
      InAppUpdate.installUpdateListener.where((s) => s == InstallStatus.downloaded).map((_) {});
}

/// Owner's flags. Defaults: soft, no minimum.
abstract class UpdateFlags {
  Future<({UpdateMode mode, int minVersionCode})> read();
}

class DefaultUpdateFlags implements UpdateFlags {
  const DefaultUpdateFlags();
  @override
  Future<({UpdateMode mode, int minVersionCode})> read() async =>
      (mode: UpdateMode.soft, minVersionCode: 0);
}

/// Reads `update_mode` and `min_version_code` from Firebase Remote Config.
/// Offline or broken: the defaults.
class RemoteConfigUpdateFlags implements UpdateFlags {
  static const modeKey = 'update_mode';
  static const minVersionKey = 'min_version_code';

  @override
  Future<({UpdateMode mode, int minVersionCode})> read() async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setDefaults({modeKey: 'soft', minVersionKey: 0});
      await rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 6),
        ),
      );
      await rc.fetchAndActivate();
      return (
        mode: UpdateMode.parse(rc.getString(modeKey)),
        minVersionCode: rc.getInt(minVersionKey),
      );
    } catch (e) {
      debugPrint('Update flags not read, using defaults: $e');
      return const DefaultUpdateFlags().read();
    }
  }
}

/// Runs the check once per app start. A flexible offer is shown at most
/// once every [flexibleEvery]; an important update is always shown.
class UpdateController extends ChangeNotifier {
  UpdateController({
    required this._prefs,
    required this._service,
    required this._flags,
    required this._currentVersionCode,
    required this._now,
    this.onPrompt,
  });

  static const lastFlexibleEntry = 'update.lastFlexible.v1';
  static const flexibleEvery = Duration(days: 3);

  final SharedPreferences _prefs;
  final UpdateService _service;
  final UpdateFlags _flags;
  final int _currentVersionCode;
  final DateTime Function() _now;

  /// For analytics ("flexible" / "immediate").
  final void Function(String kind)? onPrompt;

  StreamSubscription<void>? _sub;
  bool _readyToInstall = false;

  /// A flexible update is downloaded: show "Restart to update".
  bool get readyToInstall => _readyToInstall;

  Future<UpdateAction> run() async {
    final info = await _service.check();
    if (info == null) return UpdateAction.none;
    final flags = await _flags.read();
    var action = decideUpdate(
      info: info,
      mode: flags.mode,
      minVersionCode: flags.minVersionCode,
      currentVersionCode: _currentVersionCode,
    );
    if (action == UpdateAction.flexible && !_flexibleDue()) action = UpdateAction.none;
    // Play can fail here (no network, user cancelled, Play busy). The app
    // simply goes on; the next start tries again.
    try {
      switch (action) {
        case UpdateAction.none:
          break;
        case UpdateAction.immediate:
          onPrompt?.call('immediate');
          await _service.performImmediate();
        case UpdateAction.flexible:
          onPrompt?.call('flexible');
          await _prefs.setInt(lastFlexibleEntry, _now().millisecondsSinceEpoch);
          _sub ??= _service.downloaded.listen((_) {
            _readyToInstall = true;
            notifyListeners();
          });
          await _service.startFlexible();
      }
    } catch (e) {
      debugPrint('In-app update did not finish: $e');
    }
    return action;
  }

  bool _flexibleDue() {
    final last = _prefs.getInt(lastFlexibleEntry);
    if (last == null) return true;
    final since = _now().difference(DateTime.fromMillisecondsSinceEpoch(last));
    return since >= flexibleEvery || since.isNegative;
  }

  Future<void> installNow() async {
    _readyToInstall = false;
    notifyListeners();
    try {
      await _service.completeFlexible();
    } catch (e) {
      debugPrint('Could not install the downloaded update: $e');
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }
}
