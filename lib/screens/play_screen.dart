/// Play tab: games and money tools
library;

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../data/sample_data.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/ui.dart';
import 'budget_screen.dart';
import 'grower_screen.dart';
import 'learn_screen.dart';
import 'quiz_screen.dart';
import 'shell.dart';
import 'sort_screen.dart';

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final best = context.watch<GameState>().sortBest;
    return TabPage(
      name: 'play',
      children: [
        const PageTitle(
          'Play',
          'Quick games, plus tools for real money choices.',
        ),
        const DailyCard(),
        const SectionTitle('Games'),
        CardGrid(
          minWidth: 280,
          children: [
            _Row(
              icon: CupertinoIcons.arrow_right_arrow_left,
              title: 'Need or Want?',
              text: best > 0
                  ? 'Best round: $best sorted'
                  : 'Sort as many as you can in 45 seconds.',
              page: () => const SortScreen(),
            ),
            _Row(
              icon: CupertinoIcons.shuffle,
              title: 'Mixed quiz',
              text: 'Ten questions from every topic.',
              page: () => QuizScreen(
                title: 'Mixed quiz',
                questions: ([...allQuestions]..shuffle()).take(10).toList(),
              ),
            ),
          ],
        ),
        const SectionTitle('Tools'),
        CardGrid(
          minWidth: 280,
          children: [
            _Row(
              icon: CupertinoIcons.graph_square_fill,
              title: 'Money Grower',
              text: 'See what saving a little can become.',
              page: () => const GrowerScreen(),
            ),
            _Row(
              icon: CupertinoIcons.chart_pie_fill,
              title: 'Budget Builder',
              text: 'Split your money and compare it to 50/30/20.',
              page: () => const BudgetScreen(),
            ),
          ],
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.text,
    required this.page,
  });

  final IconData icon;
  final String title, text;
  final Widget Function() page;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return QuestCard(
      onTap: () => openPage(context, page()),
      child: Row(
        children: [
          IconTile(icon, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.label.copyWith(color: pal.ink)),
                const SizedBox(height: 2),
                Text(text, style: T.small.copyWith(color: pal.muted)),
              ],
            ),
          ),
          Icon(CupertinoIcons.chevron_right, size: 16, color: pal.muted),
        ],
      ),
    );
  }
}
