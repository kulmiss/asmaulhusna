import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app.dart';
import 'src/audio/audio_catalog.dart';
import 'src/audio/audio_controller.dart';
import 'src/data/names_repository.dart';
import 'src/state/favourites_controller.dart';
import 'src/state/settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final names = await NamesRepository.load(rootBundle);
  final audioCatalog = await AudioCatalog.load(rootBundle);

  runApp(
    AsmaulHusnaApp(
      names: names,
      favourites: FavouritesController(prefs, maxId: names.names.length),
      settings: SettingsController(prefs),
      audio: AudioController(audioCatalog),
    ),
  );
}
