import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_quest/data/sample_data.dart';
import 'package:money_quest/data/shop_data.dart';
import 'package:money_quest/main.dart';
import 'package:money_quest/models/models.dart';
import 'package:money_quest/screens/goals_screen.dart';
import 'package:money_quest/screens/grower_screen.dart';
import 'package:money_quest/services/game_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<GameState> game({
  Map<String, Object> saved = const {},
  DateTime Function()? clock,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  return GameState(await SharedPreferences.getInstance(), clock: clock);
}

void main() {
  group('content', () {
    test('every question is well formed and has a unique id', () {
      expect(allQuestions.map((q) => q.id).toSet().length, allQuestions.length);
      for (final q in allQuestions) {
        expect(q.options.length, 4, reason: q.id);
        expect(q.options.toSet().length, 4, reason: q.id);
        expect(q.correctAnswerIndex, inInclusiveRange(0, 3), reason: q.id);
      }
    });
  });

  group('game state', () {
    test('keeps coins and purchases from version 1', () async {
      final g = await game(
        saved: {
          'coins': 55,
          'streak': 3,
          'purchased_items': ['theme_gold'],
          'active_theme': 'gold',
        },
      );
      expect(g.coins, 55);
      expect(g.answerStreak, 3);
      expect(g.themeName, 'gold');
      expect(g.owns(shopItem('theme_gold')), isTrue);
      expect(g.dayStreak, 0);
    });

    test('day streak grows, survives with a saver, then resets', () async {
      var now = DateTime(2026, 3, 7, 20);
      final g = await game(clock: () => now);
      final q = allQuestions.first;
      g.answer(q, correct: true);
      g.answer(q, correct: true);
      expect(g.dayStreak, 1);
      now = DateTime(2026, 3, 8, 7); // US clocks change on this day
      expect(g.dayStreak, 1);
      g.answer(q, correct: true);
      expect(g.dayStreak, 2);

      g.coins = 50;
      expect(g.buy(shopItem('power_saver')), isTrue);
      now = DateTime(2026, 3, 10, 7);
      expect(g.dayStreak, 2);
      g.answer(q, correct: true);
      expect(g.dayStreak, 3);
      expect(g.streakSavers, 0);

      now = DateTime(2026, 3, 13);
      expect(g.dayStreak, 0);
      g.answer(q, correct: true);
      expect(g.dayStreak, 1);
      expect(g.bestDayStreak, 3);
    });

    test('daily challenge is stable for a day and pays once', () async {
      var now = DateTime(2026, 5, 1, 9);
      final g = await game(clock: () => now);
      final ids = g.dailyQuestions().map((q) => q.id).toList();
      expect(ids.length, 5);
      now = DateTime(2026, 5, 1, 22);
      expect(g.dailyQuestions().map((q) => q.id), ids);
      g.finishQuiz(score: 5, total: 5, daily: true);
      expect(g.dailyDone, isTrue);
      now = DateTime(2026, 5, 2);
      expect(g.dailyDone, isFalse);
    });

    test('cannot overspend or buy a theme twice', () async {
      final g = await game(saved: {'coins': 45});
      expect(g.buy(shopItem('theme_gold')), isFalse);
      expect(g.buy(shopItem('theme_dark')), isTrue);
      expect(g.coins, 5);
      expect(g.themeName, 'dark');
      expect(g.buy(shopItem('theme_dark')), isFalse);
    });

    test('a goal pays its reward once and survives a restart', () async {
      final g = await game();
      g.addGoal(
        const SavingsGoal(
          id: 'g',
          name: 'Bike',
          icon: 0,
          target: 20,
          weekly: 5,
        ),
      );
      expect(g.goals.single.weeksLeft, 4);
      expect(g.saveToGoal('g', 10), isFalse);
      expect(g.saveToGoal('g', 10), isTrue);
      expect(g.saveToGoal('g', 10), isFalse);
      expect(g.coins, GameState.goalReward);
      final again = GameState(await SharedPreferences.getInstance());
      expect(again.goals.single.saved, 30);
      expect(again.badges, contains('goal_hit'));
    });

    test('levels', () async {
      final g = await game();
      expect(g.level, 1);
      g.xp = 100;
      expect(g.level, 2);
      g.xp = 100000;
      expect(g.levelName, 'Money Master');
    });
  });

  test('growth matches the compound interest formula', () {
    final plain = growth(start: 100, monthly: 10, yearlyRate: 0, years: 2);
    expect(plain, [100, 220, 340]);
    // 100 * (1 + .12/12)^12
    expect(
      growth(start: 100, monthly: 0, yearlyRate: 12, years: 1).last,
      closeTo(112.68, .01),
    );
  });

  test('amounts', () {
    expect(parseAmount(r' $1,250.50 '), 1250.5);
    for (final bad in ['', 'abc', '-5', '0', 'NaN', 'Infinity']) {
      expect(parseAmount(bad), isNull, reason: bad);
    }
  });

  group('screens', () {
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    // Text overflow throws in tests, so opening each page checks its layout
    for (final (name, size, scale) in [
      ('small iPhone', const Size(320, 568), 1.0),
      ('iPhone, large text', const Size(393, 852), 1.6),
      ('iPad landscape', const Size(1180, 820), 1.0),
    ]) {
      testWidgets('every tab and page fits: $name', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        final g = await game();
        g.loadSampleProgress();
        await t.pumpWidget(MoneyQuestApp(game: g));
        await settle(t);

        Future<void> visit(String label) async {
          await t.scrollUntilVisible(
            find.text(label),
            120,
            scrollable: find.byType(Scrollable).first,
          );
          // Clear of the tab bar, which floats over the bottom of the page
          await Scrollable.ensureVisible(
            t.element(find.text(label).last),
            alignment: .4,
          );
          await settle(t);
          await t.tap(find.text(label).last);
          await settle(t);
          expect(find.bySemanticsLabel('Back'), findsWidgets, reason: label);
          await t.tap(find.bySemanticsLabel('Back').last);
          await settle(t);
        }

        await visit('Budgeting');
        await t.tap(find.text('Play').last);
        await settle(t);
        for (final page in [
          'Need or Want?',
          'Mixed quiz',
          'Money Grower',
          'Budget Builder',
        ]) {
          await visit(page);
        }
        for (final tab in ['Goals', 'Shop', 'Me']) {
          await t.tap(find.text(tab).last);
          await settle(t);
        }
      });
    }

    testWidgets('welcome, then a full quiz pays coins', (t) async {
      final g = await game();
      await t.pumpWidget(MoneyQuestApp(game: g));
      await settle(t);
      await t.enterText(find.byType(CupertinoTextField), 'Sam');
      await t.tap(find.text('Start your quest'));
      await settle(t);
      expect(find.text('Hi, Sam'), findsOneWidget);

      await t.tap(find.text('Saving Money'));
      await settle(t);
      await t.tap(find.text('Take the quiz'));
      await settle(t);
      final topic = sampleTopics.first;
      for (var i = 0; i < topic.questions.length; i++) {
        final q = topic.questions.firstWhere(
          (q) => find.text(q.question).evaluate().isNotEmpty,
        );
        await t.ensureVisible(find.text(q.options[q.correctAnswerIndex]));
        await t.tap(find.text(q.options[q.correctAnswerIndex]));
        await settle(t);
        expect(find.text('Correct!'), findsOneWidget);
        await t.tap(find.text(i == 4 ? 'See your score' : 'Next question'));
        await settle(t);
      }
      expect(find.text('5/5'), findsOneWidget);
      expect(g.coins, 25);
      expect(g.badges, containsAll(['first_quiz', 'perfect']));
      await t.pump(const Duration(seconds: 15)); // let the notes finish
      await settle(t);
    });
  });
}
