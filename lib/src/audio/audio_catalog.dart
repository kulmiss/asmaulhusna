import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Which names have an approved recitation file bundled in the app.
///
/// The list lives in assets/audio/manifest.json. It is empty until the owner
/// approves a recitation set, so every play button stays hidden.
class AudioCatalog {
  const AudioCatalog(this._files);

  static const manifestPath = 'assets/audio/manifest.json';
  static const empty = AudioCatalog({});

  final Map<int, String> _files;

  bool get isEmpty => _files.isEmpty;
  bool hasAudio(int id) => _files.containsKey(id);
  String? assetFor(int id) => _files[id];

  /// Ids that have audio, in list order (for "play all").
  List<int> get ids => _files.keys.toList()..sort();

  /// Loads the manifest and keeps only files that really exist in the app.
  /// A missing or broken manifest means "no audio", never a crash.
  static Future<AudioCatalog> load(AssetBundle bundle) async {
    try {
      final raw = await bundle.loadString(manifestPath);
      final bundled = (await AssetManifest.loadFromAssetBundle(bundle)).listAssets().toSet();
      return parse(raw, bundled: bundled);
    } on FlutterError {
      return empty;
    } on FormatException {
      return empty;
    }
  }

  /// [bundled] is the set of asset paths that exist in the app.
  static AudioCatalog parse(String raw, {required Set<String> bundled}) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Audio manifest must be an object');
    }
    final files = decoded['files'];
    if (files is! Map<String, Object?>) {
      throw const FormatException('"files" must be an object');
    }
    final result = <int, String>{};
    files.forEach((key, value) {
      final id = int.tryParse(key);
      if (id == null || id < 1 || id > 99) return;
      if (value is! String || !value.startsWith('assets/audio/')) return;
      if (!bundled.contains(value)) return;
      result[id] = value;
    });
    return AudioCatalog(result);
  }
}
