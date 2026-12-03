import 'dart:convert';
import 'dart:io';

import 'package:asmaulhusna/src/app.dart';
import 'package:asmaulhusna/src/audio/audio_catalog.dart';
import 'package:asmaulhusna/src/audio/audio_controller.dart';
import 'package:asmaulhusna/src/data/names_repository.dart';
import 'package:asmaulhusna/src/state/favourites_controller.dart';
import 'package:asmaulhusna/src/state/settings_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The real bundled content, read from disk.
NamesRepository realNames() =>
    NamesRepository.parse(File(NamesRepository.assetPath).readAsStringSync());

bool _fontsLoaded = false;

/// Loads every font in the app's font manifest, so golden images show the
/// real Arabic and Latin fonts instead of test boxes.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<Object?>;
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(entry['family']! as String);
    for (final font in (entry['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// A typical phone: 411 x 891 logical pixels.
void usePhoneSize(WidgetTester tester, {double pixelRatio = 2.0}) {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = Size(411 * pixelRatio, 891 * pixelRatio);
  addTearDown(tester.view.reset);
}

class TestApp {
  TestApp(this.prefs, this.favourites, this.settings, this.audio);

  final SharedPreferences prefs;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;
}

Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
  AudioCatalog audio = AudioCatalog.empty,
  AudioBackend Function()? backend,
}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final names = realNames();
  final app = TestApp(
    prefs,
    FavouritesController(prefs, maxId: names.names.length),
    SettingsController(prefs),
    AudioController(audio, backendFactory: backend),
  );
  await tester.pumpWidget(
    AsmaulHusnaApp(
      names: names,
      favourites: app.favourites,
      settings: app.settings,
      audio: app.audio,
    ),
  );
  await tester.pumpAndSettle();
  return app;
}
