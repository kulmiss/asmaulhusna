import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// A push message received while the app is open.
@immutable
class PushMessage {
  const PushMessage({required this.title, required this.body, this.nameId});

  final String title;
  final String body;

  /// Optional: open this name when tapped (send data key "nameId").
  final int? nameId;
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

  /// Name ids from pushes the user tapped (with data "nameId").
  Stream<int> get openedNameIds;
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
  Stream<int> get openedNameIds => const Stream.empty();
}

int? _nameIdOf(RemoteMessage m) {
  final id = int.tryParse('${m.data['nameId'] ?? ''}');
  return id != null && id >= 1 && id <= 99 ? id : null;
}

class FirebasePushService implements PushService {
  FirebasePushService._(this._messaging);

  static const topic = 'updates';

  final FirebaseMessaging _messaging;

  /// Starts Firebase. Any problem (most often: no google-services.json)
  /// gives [NoPushService], so the app always runs.
  static Future<PushService> create() async {
    try {
      await Firebase.initializeApp();
      return FirebasePushService._(FirebaseMessaging.instance);
    } catch (e) {
      debugPrint('Push is off: Firebase is not configured ($e)');
      return const NoPushService();
    }
  }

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
          nameId: _nameIdOf(m),
        ),
      );

  @override
  Stream<int> get openedNameIds {
    final controller = StreamController<int>();
    unawaited(
      _messaging.getInitialMessage().then((m) {
        final id = m == null ? null : _nameIdOf(m);
        if (id != null) controller.add(id);
      }),
    );
    final sub = FirebaseMessaging.onMessageOpenedApp.listen((m) {
      final id = _nameIdOf(m);
      if (id != null) controller.add(id);
    });
    controller.onCancel = () async {
      await sub.cancel();
      await controller.close();
    };
    return controller.stream;
  }
}
