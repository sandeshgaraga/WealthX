/// Walks through the app by itself, so CI can photograph real Liquid Glass.
/// flutter run -t tool/tour.dart
library;

import 'package:flutter/cupertino.dart';
import 'package:money_quest/data/sample_data.dart';
import 'package:money_quest/main.dart';
import 'package:money_quest/screens/budget_screen.dart';
import 'package:money_quest/screens/flashcards_screen.dart';
import 'package:money_quest/screens/grower_screen.dart';
import 'package:money_quest/screens/learn_screen.dart';
import 'package:money_quest/screens/quiz_screen.dart';
import 'package:money_quest/screens/shell.dart';
import 'package:money_quest/screens/sort_screen.dart';
import 'package:money_quest/services/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const hold = Duration(seconds: 5);

NavigatorState get _navigator {
  NavigatorState? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is StatefulElement && e.state is NavigatorState) {
      found = e.state as NavigatorState;
    } else {
      e.visitChildren(visit);
    }
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  return found!;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final game = GameState(await SharedPreferences.getInstance());
  await game.reset();
  runApp(MoneyQuestApp(game: game));
  await Future<void>.delayed(const Duration(seconds: 6));
  game.loadSampleProgress();

  final topic = sampleTopics[1];
  final pages = <Widget>[
    for (var tab = 0; tab < 5; tab++) Shell(initialTab: tab),
    TopicScreen(topic: topic),
    FlashCardsScreen(topic: topic),
    QuizScreen(title: topic.title, questions: topic.questions),
    const SortScreen(),
    const GrowerScreen(),
    const BudgetScreen(),
  ];
  Future<void> show(Widget page) async {
    _navigator.pushAndRemoveUntil(
      PageRouteBuilder<void>(pageBuilder: (_, _, _) => page),
      (_) => false,
    );
    await Future<void>.delayed(hold);
  }

  for (final page in pages) {
    await show(page);
  }
  game.setAppearance(AppearanceMode.dark);
  await show(const Shell());
  await show(const Shell(initialTab: 4));
}
