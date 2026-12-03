import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_catalog.dart';

/// The small part of an audio player we need. Lets tests use a fake.
abstract class AudioBackend {
  /// Index in the current queue that is playing (or loaded).
  Stream<int?> get indexStream;
  Stream<bool> get playingStream;

  /// Fires when the whole queue has finished.
  Stream<void> get completedStream;

  Future<void> setQueue(List<String> assetPaths, {int initialIndex = 0});

  /// Starts playback. Does not wait for the end of the audio.
  void play();
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioBackend implements AudioBackend {
  JustAudioBackend([AudioPlayer? player]) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<int?> get indexStream => _player.currentIndexStream;

  @override
  Stream<bool> get playingStream => _player.playerStateStream.map(
    (s) => s.playing && s.processingState != ProcessingState.completed,
  );

  @override
  Stream<void> get completedStream =>
      _player.processingStateStream.where((s) => s == ProcessingState.completed).map((_) {});

  @override
  Future<void> setQueue(List<String> assetPaths, {int initialIndex = 0}) => _player.setAudioSources(
    [for (final p in assetPaths) AudioSource.asset(p)],
    initialIndex: initialIndex,
  );

  @override
  void play() => unawaited(_player.play());

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}

/// Plays one name, or all names that have audio, one after another.
class AudioController extends ChangeNotifier {
  /// The player is only created on first use, so a build without audio
  /// never starts an audio player at all.
  AudioController(this.catalog, {AudioBackend Function()? backendFactory})
    : _backendFactory = backendFactory ?? JustAudioBackend.new;

  final AudioCatalog catalog;
  final AudioBackend Function() _backendFactory;
  AudioBackend? _backendOrNull;
  final List<StreamSubscription<Object?>> _subs = [];

  AudioBackend get _backend => _backendOrNull ??= _createBackend();

  AudioBackend _createBackend() {
    final b = _backendFactory();
    _subs.addAll([
      b.indexStream.listen(_onIndex),
      b.playingStream.listen(_onPlaying),
      b.completedStream.listen((_) => _reset()),
    ]);
    return b;
  }

  List<int> _queueIds = const [];
  int? _currentId;
  bool _playing = false;
  bool _playingAll = false;
  Object? _lastError;

  /// False while no approved audio exists: the UI hides every play button.
  bool get available => !catalog.isEmpty;
  bool canPlay(int id) => catalog.hasAudio(id);
  int? get currentId => _currentId;
  bool get playing => _playing;
  bool get playingAll => _playingAll;
  Object? get lastError => _lastError;

  bool isPlaying(int id) => _playing && _currentId == id;

  Future<void> playOne(int id) async {
    final asset = catalog.assetFor(id);
    if (asset == null) throw StateError('No audio for name $id');
    await _start([id], [asset], all: false);
  }

  /// Plays every name with audio, starting at [startId] (or the first one).
  Future<void> playAll({int? startId}) async {
    var ids = catalog.ids;
    if (ids.isEmpty) throw StateError('No audio to play');
    if (startId != null) {
      final from = ids.indexWhere((i) => i >= startId);
      if (from > 0) ids = ids.sublist(from);
    }
    await _start(ids, [for (final i in ids) catalog.assetFor(i)!], all: true);
  }

  Future<void> stop() async {
    await _backendOrNull?.stop();
    _reset();
  }

  Future<void> _start(List<int> ids, List<String> assets, {required bool all}) async {
    try {
      await _backend.stop();
      _queueIds = ids;
      _playingAll = all;
      _currentId = ids.first;
      _lastError = null;
      await _backend.setQueue(assets);
      _backend.play();
    } catch (e) {
      // A broken file must not break the app: show nothing playing.
      _lastError = e;
      _reset();
      return;
    }
    notifyListeners();
  }

  void _onIndex(int? index) {
    if (index == null || index < 0 || index >= _queueIds.length) return;
    _currentId = _queueIds[index];
    notifyListeners();
  }

  void _onPlaying(bool playing) {
    if (_playing == playing) return;
    _playing = playing;
    notifyListeners();
  }

  void _reset() {
    _queueIds = const [];
    _currentId = null;
    _playing = false;
    _playingAll = false;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    final backend = _backendOrNull;
    if (backend != null) unawaited(backend.dispose());
    super.dispose();
  }
}
