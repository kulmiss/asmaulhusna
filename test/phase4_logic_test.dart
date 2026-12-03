import 'package:asmaulhusna/src/review/review_controller.dart';
import 'package:asmaulhusna/src/state/app_opens.dart';
import 'package:asmaulhusna/src/telemetry/telemetry.dart';
import 'package:asmaulhusna/src/update/update_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<SharedPreferences> _prefs([Map<String, Object> v = const {}]) async {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

const PlayUpdateInfo _none = (
  available: false,
  flexibleAllowed: false,
  immediateAllowed: false,
  priority: 0,
);
const PlayUpdateInfo _both = (
  available: true,
  flexibleAllowed: true,
  immediateAllowed: true,
  priority: 0,
);

void main() {
  group('analytics allow-list (no personal data)', () {
    test('allowed events with small numbers or fixed words pass', () {
      expect(blockReason('name_open', {'name_id': 7}), isNull);
      expect(blockReason('quiz_complete', {'score': 8, 'total': 10}), isNull);
      expect(blockReason('theme', {'mode': 'dark'}), isNull);
    });

    test('unknown events, unknown fields and free text are blocked', () {
      expect(blockReason('login', {}), isNotNull);
      expect(blockReason('name_open', {'email': 'a@b.c'}), isNotNull);
      expect(blockReason('theme', {'mode': 'John Smith'}), isNotNull);
      expect(blockReason('theme', {'mode': 'a' * 21}), isNotNull);
      expect(blockReason('name_open', {'name_id': -1}), isNotNull);
      expect(blockReason('name_open', {'name_id': 1.5}), isNotNull);
    });

    test('no event or field name hints at personal data', () {
      final words = [
        ...allowedEvents.keys,
        for (final f in allowedEvents.values) ...f,
        ...allowedScreens,
      ];
      for (final w in words) {
        expect(
          w,
          isNot(matches(RegExp(r'email|phone|user|name$|ad_id|location|device'))),
          reason: w,
        );
      }
    });

    test('switch off: nothing is sent; switch on again: sent', () async {
      final fake = FakeTelemetry();
      final c = TelemetryController(await _prefs(), fake);
      expect(c.enabled, isTrue); // on by default
      await c.setEnabled(false);
      expect(fake.collection, isFalse);
      c.event('reminder', {'on': 1});
      c.screen('quiz');
      expect(fake.events, isEmpty);
      expect(fake.screens, isEmpty);
      await c.setEnabled(true);
      c.event('reminder', {'on': 1});
      expect(fake.eventNames, ['reminder']);
    });

    test('without Firebase nothing happens and nothing breaks', () async {
      final c = TelemetryController(await _prefs(), const NoTelemetry());
      expect(c.available, isFalse);
      c.event('reminder', {'on': 1});
      await c.setEnabled(false);
    });
  });

  group('decideUpdate', () {
    UpdateAction d(
      PlayUpdateInfo i, {
      UpdateMode mode = UpdateMode.soft,
      int min = 0,
      int cur = 5,
    }) => decideUpdate(info: i, mode: mode, minVersionCode: min, currentVersionCode: cur);

    test('no update: nothing, whatever the flags', () {
      expect(d(_none, mode: UpdateMode.forced, min: 99), UpdateAction.none);
    });

    test('small update: flexible (soft), nothing when off', () {
      expect(d(_both), UpdateAction.flexible);
      expect(d(_both, mode: UpdateMode.off), UpdateAction.none);
    });

    test('important: forced flag, below minimum version, or priority 4+', () {
      expect(d(_both, mode: UpdateMode.forced), UpdateAction.immediate);
      expect(d(_both, min: 6), UpdateAction.immediate);
      expect(d(_both, mode: UpdateMode.off, min: 6), UpdateAction.immediate);
      expect(
        d((available: true, flexibleAllowed: true, immediateAllowed: true, priority: 4)),
        UpdateAction.immediate,
      );
      expect(
        d((available: true, flexibleAllowed: true, immediateAllowed: true, priority: 3)),
        UpdateAction.flexible,
      );
    });

    test('falls back when Play does not allow a type', () {
      const flexOnly = (
        available: true,
        flexibleAllowed: true,
        immediateAllowed: false,
        priority: 5,
      );
      const neither = (
        available: true,
        flexibleAllowed: false,
        immediateAllowed: false,
        priority: 5,
      );
      expect(d(flexOnly), UpdateAction.flexible);
      expect(d(neither), UpdateAction.none);
    });

    test('flag text is read safely', () {
      expect(UpdateMode.parse('FORCED '), UpdateMode.forced);
      expect(UpdateMode.parse('off'), UpdateMode.off);
      expect(UpdateMode.parse('nonsense'), UpdateMode.soft);
    });
  });

  group('UpdateController', () {
    test('flexible: at most once every 3 days; ready-to-install after download', () async {
      var now = DateTime(2026, 12, 3);
      final prefs = await _prefs();
      final s = FakeUpdateService()..info = _both;
      final kinds = <String>[];
      final c = UpdateController(
        prefs: prefs,
        service: s,
        flags: FakeFlags(),
        currentVersionCode: 5,
        now: () => now,
        onPrompt: kinds.add,
      );
      expect(await c.run(), UpdateAction.flexible);
      expect(s.flexibleStarts, 1);
      s.finishDownload();
      await pumpEventQueue();
      expect(c.readyToInstall, isTrue);
      await c.installNow();
      expect(s.completes, 1);
      expect(c.readyToInstall, isFalse);

      now = now.add(const Duration(days: 1));
      expect(await c.run(), UpdateAction.none); // too soon to ask again
      now = now.add(const Duration(days: 3));
      expect(await c.run(), UpdateAction.flexible);
      expect(kinds, ['flexible', 'flexible']);
      c.dispose();
      await s.close();
    });

    test('important update is always shown, even right after a flexible one', () async {
      final prefs = await _prefs({
        UpdateController.lastFlexibleEntry: DateTime(2026, 12, 3).millisecondsSinceEpoch,
      });
      final s = FakeUpdateService()..info = _both;
      final c = UpdateController(
        prefs: prefs,
        service: s,
        flags: FakeFlags(UpdateMode.forced),
        currentVersionCode: 5,
        now: () => DateTime(2026, 12, 3, 1),
      );
      expect(await c.run(), UpdateAction.immediate);
      expect(s.immediateRuns, 1);
      c.dispose();
      await s.close();
    });

    test('cannot check (not from Play, offline): nothing happens', () async {
      final s = FakeUpdateService();
      final c = UpdateController(
        prefs: await _prefs(),
        service: s,
        flags: FakeFlags(UpdateMode.forced),
        currentVersionCode: 5,
        now: DateTime.now,
      );
      expect(await c.run(), UpdateAction.none);
      c.dispose();
      await s.close();
    });
  });

  group('ReviewController', () {
    late FakeReviewService service;
    late SharedPreferences prefs;
    var now = DateTime(2026, 12, 3);

    Future<ReviewController> make({int opens = 2, Map<String, Object> saved = const {}}) async {
      prefs = await _prefs({AppOpens.prefsEntry: opens, ...saved});
      service = FakeReviewService();
      now = DateTime(2026, 12, 3);
      return ReviewController(prefs: prefs, service: service, now: () => now);
    }

    test('never on the first open', () async {
      final c = await make(opens: 1);
      expect(await c.onQuizFinished(score: 10, total: 10), isFalse);
      expect(service.requests, 0);
    });

    test('good quiz asks; short or weak quiz does not', () async {
      final c = await make();
      expect(await c.onQuizFinished(score: 9, total: 9), isFalse); // under 10 questions
      expect(await c.onQuizFinished(score: 6, total: 10), isFalse); // under 70%
      expect(await c.onQuizFinished(score: 7, total: 10), isTrue);
      expect(service.requests, 1);
    });

    test('20 learned asks once; then waits 120 days', () async {
      final c = await make();
      expect(await c.onLearnedCount(19), isFalse);
      expect(await c.onLearnedCount(20), isTrue);
      expect(await c.onLearnedCount(21), isFalse); // milestone used
      expect(await c.onQuizFinished(score: 10, total: 10), isFalse); // cooldown
      now = now.add(const Duration(days: 121));
      expect(await c.onQuizFinished(score: 10, total: 10), isTrue);
      expect(service.requests, 2);
    });

    test('Play review not available: does not count as asked', () async {
      final c = await make();
      service.available = false;
      expect(await c.onQuizFinished(score: 10, total: 10), isFalse);
      expect(prefs.getInt(ReviewController.lastAskedEntry), isNull);
    });
  });

  test('AppOpens counts', () async {
    final prefs = await _prefs();
    expect(AppOpens.count(prefs), 0);
    expect(await AppOpens.increment(prefs), 1);
    expect(await AppOpens.increment(prefs), 2);
  });
}
