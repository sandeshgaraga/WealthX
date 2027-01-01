/// Walks through the app by itself, so CI can photograph real Liquid Glass.
/// flutter run -t tool/tour.dart
library;

import 'dart:io';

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

/// tool/photographer.py listens here and answers once it has the photo
Future<void> _tell(String name) async {
  try {
    final request = await HttpClient().getUrl(
      Uri.parse('http://127.0.0.1:8099/$name'),
    );
    await (await request.close()).drain<void>();
  } on Exception catch (e) {
    debugPrint('$name: $e');
  }
}

/// Scrolls the page that is showing, to see text pass behind the bars
void _scroll(double offset) {
  void visit(Element e) {
    if (e is StatefulElement && e.state is ScrollableState) {
      (e.state as ScrollableState).position.jumpTo(offset);
    } else {
      e.visitChildren(visit);
    }
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
}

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
  Future<void> photo(String name) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    await _tell(name);
  }

  await Future<void>.delayed(const Duration(seconds: 5));
  await photo('00-welcome');
  game.loadSampleProgress();

  Future<void> show(String name, Widget page) async {
    _navigator.pushAndRemoveUntil(
      PageRouteBuilder<void>(pageBuilder: (_, _, _) => page),
      (_) => false,
    );
    await photo(name);
  }

  final topic = sampleTopics[1];
  // How soon the first native glass appears after the welcome page
  _navigator.pushAndRemoveUntil(
    PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Shell()),
    (_) => false,
  );
  for (var i = 1; i <= 6; i++) {
    await Future<void>.delayed(const Duration(seconds: 1));
    await _tell('00-first-$i');
  }
  const tabs = ['learn', 'play', 'goals', 'shop', 'me'];
  for (final (i, tab) in tabs.indexed) {
    await show('0${i + 1}-$tab', Shell(initialTab: i));
  }
  await show('06-topic', TopicScreen(topic: topic));
  await show('07-cards', FlashCardsScreen(topic: topic));
  await show(
    '08-quiz',
    QuizScreen(title: topic.title, questions: topic.questions),
  );
  await show('09-sort', const SortScreen());
  await show('10-grower', const GrowerScreen());
  await show('11-budget', const BudgetScreen());

  await show('11-learn-top', const Shell());
  _scroll(150);
  await photo('11-learn-scrolled');

  // A real push and pop, to see the native views come back
  await show('12-before-push', const Shell());
  _navigator.push(
    CupertinoPageRoute<void>(builder: (_) => TopicScreen(topic: topic)),
  );
  await photo('13-pushed');
  _navigator.pop();
  await photo('14-popped');

  game.setAppearance(AppearanceMode.dark);
  await show('15-dark-learn', const Shell());
  await show('16-dark-me', const Shell(initialTab: 4));
  await _tell('done');
}
