import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'push_link.dart';

/// A push message received while the app is open.
@immutable
class PushMessage {
  const PushMessage({required this.title, required this.body, this.tap});

  final String title;
  final String body;

  /// Optional: what a tap opens (data key "nameId" or "link").
  final PushTap? tap;
}

/// Optional push (FCM). [available] is false when Firebase is not set up
/// (no google-services.json): then everything here does nothing.
abstract class PushService {
  bool get available;
  Future<bool> requestPermission();

  /// Subscribes to (or leaves) the "updates" topic. No token exists before
  /// the user agrees.
  Future<void> setSubscribed(bool on);
  Stream<PushMessage> get foregroundMessages;

  /// Pushes the user tapped that open a name or a link.
  Stream<PushTap> get openedTaps;
}

class NoPushService implements PushService {
  const NoPushService();

  @override
  bool get available => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> setSubscribed(bool on) async {}
  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();
  @override
  Stream<PushTap> get openedTaps => const Stream.empty();
}

PushTap? _tapOf(RemoteMessage m) => tapFromData(m.data);

class FirebasePushService implements PushService {
  FirebasePushService._(this._messaging);

  static const topic = 'updates';

  final FirebaseMessaging _messaging;

  /// [firebaseReady] comes from initFirebase(). Without Firebase (most
  /// often: no google-services.json) this gives [NoPushService].
  static PushService create({required bool firebaseReady}) =>
      firebaseReady ? FirebasePushService._(FirebaseMessaging.instance) : const NoPushService();

  @override
  bool get available => true;

  @override
  Future<bool> requestPermission() async {
    final s = await _messaging.requestPermission();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<void> setSubscribed(bool on) async {
    try {
      if (on) {
        await _messaging.setAutoInitEnabled(true);
        await _messaging.subscribeToTopic(topic);
      } else {
        await _messaging.unsubscribeFromTopic(topic);
        await _messaging.setAutoInitEnabled(false);
        await _messaging.unregister();
      }
    } catch (e) {
      // Offline or Play services missing: try again on the next start.
      debugPrint('Push subscription change failed: $e');
    }
  }

  @override
  Stream<PushMessage> get foregroundMessages => FirebaseMessaging.onMessage
      .where((m) => m.notification != null)
      .map(
        (m) => PushMessage(
          title: m.notification!.title ?? '',
          body: m.notification!.body ?? '',
          tap: _tapOf(m),
        ),
      );

  @override
  Stream<PushTap> get openedTaps {
    final controller = StreamController<PushTap>();
    unawaited(
      _messaging.getInitialMessage().then((m) {
        final tap = m == null ? null : _tapOf(m);
        if (tap != null) controller.add(tap);
      }),
    );
    final sub = FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final tap = _tapOf(m);
      if (tap != null) controller.add(tap);
    });
    controller.onCancel = () async {
      await sub.cancel();
      await controller.close();
    };
    return controller.stream;
  }
}
