import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'audio/audio_controller.dart';
import 'data/names_repository.dart';
import 'state/favourites_controller.dart';
import 'state/settings_controller.dart';
import 'theme/lantern_theme.dart';
import 'ui/home_shell.dart';

class AsmaulHusnaApp extends StatelessWidget {
  const AsmaulHusnaApp({
    super.key,
    required this.names,
    required this.favourites,
    required this.settings,
    required this.audio,
  });

  final NamesRepository names;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      names: names,
      favourites: favourites,
      settings: settings,
      audio: audio,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          title: 'Asmaul Husna',
          debugShowCheckedModeBanner: false,
          theme: buildLanternTheme(Brightness.light),
          darkTheme: buildLanternTheme(Brightness.dark),
          themeMode: switch (settings.themeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          },
          home: const HomeShell(),
        ),
      ),
    );
  }
}
