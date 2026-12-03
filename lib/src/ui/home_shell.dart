import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/patterns.dart';
import '../app_scope.dart';
import 'favourites_screen.dart';
import 'learn_screen.dart';
import 'names_screen.dart';
import 'quiz_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.quizRandom});

  /// Only for tests: a seeded random makes quiz questions repeatable.
  final Random? quizRandom;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _screens = ['names', 'learn', 'quiz', 'favourites', 'settings'];
  int _tab = 0;
  bool _tracked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_tracked) {
      _tracked = true;
      AppScope.of(context).telemetry.screen(_screens[_tab]);
    }
  }

  void _select(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    AppScope.of(context).telemetry.screen(_screens[i]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LanternBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: [
              const NamesScreen(),
              const LearnScreen(),
              QuizScreen(random: widget.quizRandom),
              const FavouritesScreen(),
              const SettingsScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Names',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz),
            label: 'Quiz',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favourites',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
