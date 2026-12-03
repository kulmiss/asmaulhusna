import 'dart:async';

import 'package:asmaulhusna/src/audio/audio_catalog.dart';
import 'package:asmaulhusna/src/audio/audio_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBackend implements AudioBackend {
  final index = StreamController<int?>.broadcast(sync: true);
  final playingCtl = StreamController<bool>.broadcast(sync: true);
  final completed = StreamController<void>.broadcast(sync: true);
  List<String>? queue;
  int plays = 0;
  int stops = 0;
  bool disposed = false;
  Object? failOnSet;

  @override
  Stream<int?> get indexStream => index.stream;
  @override
  Stream<bool> get playingStream => playingCtl.stream;
  @override
  Stream<void> get completedStream => completed.stream;

  @override
  Future<void> setQueue(List<String> assetPaths, {int initialIndex = 0}) async {
    if (failOnSet != null) throw failOnSet!;
    queue = assetPaths;
  }

  @override
  void play() {
    plays++;
    playingCtl.add(true);
    index.add(0);
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Future<void> dispose() async {
    disposed = true;
    await Future.wait([index.close(), playingCtl.close(), completed.close()]);
  }
}

const _catalog = AudioCatalog({
  2: 'assets/audio/002.m4a',
  5: 'assets/audio/005.m4a',
  9: 'assets/audio/009.m4a',
});

void main() {
  group('AudioCatalog.parse', () {
    test('empty manifest means no audio', () {
      final c = AudioCatalog.parse('{"files": {}}', bundled: const {});
      expect(c.isEmpty, isTrue);
      expect(c.hasAudio(1), isFalse);
    });

    test('keeps only valid, bundled files', () {
      final c = AudioCatalog.parse(
        '{"files": {"1": "assets/audio/001.m4a", "2": "assets/audio/missing.m4a",'
        ' "100": "assets/audio/100.m4a", "x": "assets/audio/x.m4a",'
        ' "3": "/sdcard/evil.m4a", "4": 7}}',
        bundled: const {'assets/audio/001.m4a', 'assets/audio/100.m4a', '/sdcard/evil.m4a'},
      );
      expect(c.ids, [1]);
      expect(c.assetFor(1), 'assets/audio/001.m4a');
    });

    test('broken manifest shape is an error for parse', () {
      expect(() => AudioCatalog.parse('[]', bundled: const {}), throwsFormatException);
      expect(() => AudioCatalog.parse('{"files": []}', bundled: const {}), throwsFormatException);
    });

    testWidgets('the shipped manifest is empty: play stays hidden', (tester) async {
      final c = await AudioCatalog.load(rootBundle);
      expect(c.isEmpty, isTrue);
    });
  });

  group('AudioController', () {
    test('no audio: not available, no player is created', () {
      var created = 0;
      final c = AudioController(
        AudioCatalog.empty,
        backendFactory: () {
          created++;
          return FakeBackend();
        },
      );
      expect(c.available, isFalse);
      expect(c.canPlay(1), isFalse);
      expect(() => c.playOne(1), throwsStateError);
      expect(c.playAll, throwsStateError);
      c.dispose();
      expect(created, 0);
    });

    test('play one name', () async {
      final b = FakeBackend();
      final c = AudioController(_catalog, backendFactory: () => b);
      await c.playOne(5);
      expect(b.queue, ['assets/audio/005.m4a']);
      expect(b.plays, 1);
      expect(c.currentId, 5);
      expect(c.isPlaying(5), isTrue);
      expect(c.playingAll, isFalse);
      b.completed.add(null);
      expect(c.currentId, isNull);
      expect(c.playing, isFalse);
    });

    test('play all follows the queue and can start later', () async {
      final b = FakeBackend();
      final c = AudioController(_catalog, backendFactory: () => b);
      await c.playAll(startId: 4);
      expect(b.queue, ['assets/audio/005.m4a', 'assets/audio/009.m4a']);
      expect(c.playingAll, isTrue);
      b.index.add(1);
      expect(c.currentId, 9);
      b.index.add(7); // out of range: ignored
      expect(c.currentId, 9);
      await c.stop();
      expect(c.playingAll, isFalse);
      expect(c.currentId, isNull);
    });

    test('a broken file does not crash and shows nothing playing', () async {
      final b = FakeBackend()..failOnSet = Exception('bad file');
      final c = AudioController(_catalog, backendFactory: () => b);
      await c.playOne(2);
      expect(c.lastError, isNotNull);
      expect(c.currentId, isNull);
      expect(c.playing, isFalse);
    });

    test('dispose releases the player', () async {
      final b = FakeBackend();
      final c = AudioController(_catalog, backendFactory: () => b);
      await c.playOne(2);
      c.dispose();
      expect(b.disposed, isTrue);
    });
  });
}
