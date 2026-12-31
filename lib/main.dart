/// MoneyQuest by CapitalIQ
library;

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'services/game_state.dart';
import 'theme/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final game = GameState(prefs);
  // flutter run --dart-define=SAMPLE=true starts with sample progress
  if (const bool.fromEnvironment('SAMPLE')) game.loadSampleProgress();
  runApp(MoneyQuestApp(game: game));
}

class MoneyQuestApp extends StatelessWidget {
  const MoneyQuestApp({super.key, required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: game,
      child: Consumer<GameState>(
        builder: (context, game, _) => MaterialApp(
          title: 'MoneyQuest',
          debugShowCheckedModeBanner: false,
          theme: questTheme(game.themeName, Brightness.light),
          darkTheme: questTheme(game.themeName, Brightness.dark),
          themeMode: switch (game.appearance) {
            AppearanceMode.system => ThemeMode.system,
            AppearanceMode.light => ThemeMode.light,
            AppearanceMode.dark => ThemeMode.dark,
          },
          // Keeps the native glass underneath sheets and dialogs
          navigatorObservers: [CNTabBarRouteObserver()],
          home: game.welcomed ? const Shell() : const WelcomeScreen(),
        ),
      ),
    );
  }
}
