import 'dart:async';

import 'package:asmaulhusna/src/notifications/local_notifier.dart';
import 'package:asmaulhusna/src/push/push_service.dart';

class FakeNotifier implements LocalNotifier {
  bool allow = true;
  int permissionAsks = 0;
  final List<ScheduledNote> scheduled = [];
  final List<int> cancelled = [];
  final List<String> shown = [];

  @override
  Future<void> init({required void Function(String? payload) onOpen}) async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allow;
  }

  @override
  Future<void> schedule(List<ScheduledNote> notes) async => scheduled.addAll(notes);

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
  final opened = StreamController<int>.broadcast();

  @override
  Future<bool> requestPermission() async => allow;

  @override
  Future<void> setSubscribed(bool on) async {
    subscribeCalls++;
    subscribed = on;
  }

  @override
  Stream<PushMessage> get foregroundMessages => messages.stream;

  @override
  Stream<int> get openedNameIds => opened.stream;

  Future<void> close() async {
    await messages.close();
    await opened.close();
  }
}
