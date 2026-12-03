import 'package:asmaulhusna/src/push/push_controller.dart';
import 'package:asmaulhusna/src/push/push_service.dart';
import 'package:asmaulhusna/src/state/app_opens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late SharedPreferences prefs;

  Future<PushController> make(PushService service, [Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues(saved);
    prefs = await SharedPreferences.getInstance();
    return PushController(prefs: prefs, service: service);
  }

  test('Firebase not set up: never asks, cannot opt in', () async {
    final c = await make(const NoPushService());
    for (var i = 0; i < 5; i++) {
      await AppOpens.increment(prefs);
      await c.onAppStart();
    }
    expect(c.available, isFalse);
    expect(c.shouldAsk, isFalse);
    expect(await c.setOptIn(true), isFalse);
  });

  test('never asks on the first open, asks from the second', () async {
    final c = await make(FakePush());
    await AppOpens.increment(prefs);
    await c.onAppStart();
    expect(c.shouldAsk, isFalse);
    await AppOpens.increment(prefs);
    await c.onAppStart();
    expect(c.shouldAsk, isTrue);
  });

  test('"Not now" means we do not ask again, even later', () async {
    final push = FakePush();
    final c = await make(push, {PushController.opensEntry: 1});
    await AppOpens.increment(prefs);
    await c.onAppStart();
    await c.decline();
    expect(c.shouldAsk, isFalse);
    expect(push.subscribeCalls, 0);
    final again = PushController(prefs: prefs, service: push);
    await AppOpens.increment(prefs);
    await again.onAppStart();
    expect(again.shouldAsk, isFalse);
  });

  test('"Yes": permission, then subscribe', () async {
    final push = FakePush();
    final c = await make(push, {PushController.opensEntry: 1});
    await AppOpens.increment(prefs);
    await c.onAppStart();
    expect(await c.accept(), isTrue);
    expect(c.optedIn, isTrue);
    expect(push.subscribed, isTrue);
    expect(c.shouldAsk, isFalse);
  });

  test('"Yes" but the phone refuses: not subscribed, not asked again', () async {
    final push = FakePush(allow: false);
    final c = await make(push, {PushController.opensEntry: 1});
    await AppOpens.increment(prefs);
    await c.onAppStart();
    expect(await c.accept(), isFalse);
    expect(c.optedIn, isFalse);
    expect(push.subscribed, isFalse);
    expect(c.shouldAsk, isFalse);
  });

  test('opted in: re-subscribes on start; turning off unsubscribes', () async {
    final push = FakePush();
    final c = await make(push, {PushController.optInEntry: true});
    await AppOpens.increment(prefs);
    await c.onAppStart();
    expect(push.subscribed, isTrue);
    await c.setOptIn(false);
    expect(push.subscribed, isFalse);
    expect(prefs.getBool(PushController.optInEntry), isFalse);
  });
}
