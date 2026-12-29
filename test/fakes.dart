import 'dart:async';

import 'package:asmaulhusna/src/notifications/local_notifier.dart';
import 'package:asmaulhusna/src/push/push_link.dart';
import 'package:asmaulhusna/src/push/push_service.dart';
import 'package:asmaulhusna/src/review/review_controller.dart';
import 'package:asmaulhusna/src/telemetry/telemetry.dart';
import 'package:asmaulhusna/src/update/update_controller.dart';

class FakeNotifier implements LocalNotifier {
  bool allow = true;
  int permissionAsks = 0;

  /// When set, requestPermission waits for it (to test double taps).
  Completer<void>? holdPermission;

  /// When set, schedule waits for it (to test races).
  Completer<void>? holdSchedule;

  /// True while a schedule call is waiting on [holdSchedule].
  bool waitingInSchedule = false;
  final List<ScheduledNote> scheduled = [];
  final List<int> cancelled = [];
  final List<String> shown = [];

  /// Android "Alarms & reminders" (exact alarms).
  bool exactAllowed = false;
  bool grantExactOnAsk = true;
  int exactAsks = 0;
  bool? lastExact;

  @override
  Future<void> init({required void Function(String? payload) onOpen}) async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    await holdPermission?.future;
    return allow;
  }

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<bool> requestExactPermission() async {
    exactAsks++;
    if (grantExactOnAsk) exactAllowed = true;
    return exactAllowed;
  }

  @override
  Future<void> schedule(List<ScheduledNote> notes, {required bool exact}) async {
    if (holdSchedule != null) {
      waitingInSchedule = true;
      await holdSchedule!.future;
      waitingInSchedule = false;
    }
    lastExact = exact;
    scheduled.addAll(notes);
  }

  @override
  Future<void> cancel(Iterable<int> notificationIds) async {
    cancelled.addAll(notificationIds);
    scheduled.removeWhere((n) => notificationIds.contains(n.notificationId));
  }

  @override
  Future<void> showNow({
    required int notificationId,
    required String channel,
    required String title,
    required String body,
    String? payload,
  }) async => shown.add(title);
}

class FakePush implements PushService {
  FakePush({this.available = true, this.allow = true});

  @override
  final bool available;
  bool allow;
  bool subscribed = false;
  int subscribeCalls = 0;
  final messages = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushTap>.broadcast();

  /// Makes the permission request fail, like a real PlatformException.
  Object? failPermissionWith;

  @override
  Future<bool> requestPermission() async {
    if (failPermissionWith != null) throw failPermissionWith!;
    return allow;
  }

  @override
  Future<void> setSubscribed(bool on) async {
    subscribeCalls++;
    subscribed = on;
  }

  @override
  Stream<PushMessage> get foregroundMessages => messages.stream;

  @override
  Stream<PushTap> get openedTaps => opened.stream;

  Future<void> close() async {
    await messages.close();
    await opened.close();
  }
}

class FakeTelemetry implements Telemetry {
  FakeTelemetry({this.available = true});

  @override
  final bool available;
  final List<String> screens = [];
  final List<(String, Map<String, Object>)> events = [];
  final List<Object> errors = [];
  bool? collection;

  @override
  void screen(String name) => screens.add(name);

  @override
  void event(String name, [Map<String, Object> params = const {}]) {
    // Same rule as the real one: blocked events fail the test.
    final reason = blockReason(name, params);
    if (reason != null) throw StateError('Blocked analytics event: $reason');
    events.add((name, params));
  }

  @override
  Future<void> recordError(Object error, StackTrace? stack, {bool fatal = false}) async =>
      errors.add(error);

  @override
  Future<void> setCollectionEnabled(bool on) async => collection = on;

  List<String> get eventNames => [for (final e in events) e.$1];
}

class FakeUpdateService implements UpdateService {
  PlayUpdateInfo? info;

  /// Makes the Play calls fail, like a real PlatformException.
  Object? failWith;
  int flexibleStarts = 0;
  int immediateRuns = 0;
  int completes = 0;
  final _downloaded = StreamController<void>.broadcast();

  void finishDownload() => _downloaded.add(null);

  @override
  Future<PlayUpdateInfo?> check() async => info;
  @override
  Future<bool> startFlexible() async {
    flexibleStarts++;
    if (failWith != null) throw failWith!;
    return true;
  }

  @override
  Future<void> completeFlexible() async {
    completes++;
    if (failWith != null) throw failWith!;
  }

  @override
  Future<void> performImmediate() async {
    immediateRuns++;
    if (failWith != null) throw failWith!;
  }

  @override
  Stream<void> get downloaded => _downloaded.stream;

  Future<void> close() => _downloaded.close();
}

class FakeFlags implements UpdateFlags {
  FakeFlags([this.mode = UpdateMode.soft, this.minVersionCode = 0]);
  UpdateMode mode;
  int minVersionCode;
  @override
  Future<({UpdateMode mode, int minVersionCode})> read() async =>
      (mode: mode, minVersionCode: minVersionCode);
}

class FakeReviewService implements ReviewService {
  bool available = true;
  int requests = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<void> request() async => requests++;
}
