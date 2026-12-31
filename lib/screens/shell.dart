/// The five tabs, with the logo, streak and coins on top
library;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'goals_screen.dart';
import 'learn_screen.dart';
import 'me_screen.dart';
import 'play_screen.dart';
import 'shop_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, this.initialTab = const int.fromEnvironment('TAB')});

  final int initialTab;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  static const _tabs = [
    QuestTab('Learn', CupertinoIcons.book_fill, 'book.fill'),
    QuestTab('Play', CupertinoIcons.gamecontroller_fill, 'gamecontroller.fill'),
    QuestTab('Goals', CupertinoIcons.scope, 'target'),
    QuestTab('Shop', CupertinoIcons.bag_fill, 'bag.fill'),
    QuestTab(
      'Me',
      CupertinoIcons.person_crop_circle_fill,
      'person.crop.circle.fill',
    ),
  ];
  static const _pages = [
    LearnScreen(),
    PlayScreen(),
    GoalsScreen(),
    ShopScreen(),
    MeScreen(),
  ];

  late int _index = widget.initialTab;
  final _bucket = PageStorageBucket();

  @override
  Widget build(BuildContext context) {
    return Backdrop(
      child: GlassTabScaffold(
        tabs: _tabs,
        index: _index,
        onTap: (i) {
          if (i == _index) return;
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        body: PageStorage(
          bucket: _bucket,
          child: Stack(
            children: [
              KeyedSubtree(key: ValueKey(_index), child: _pages[_index]),
              const Positioned(top: 0, left: 0, right: 0, child: _TopBar()),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 6,
        bottom: 14,
      ),
      // Pages scroll underneath and fade out, so the glass has something to bend
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            pal.skyTop,
            pal.skyTop.withValues(alpha: .85),
            pal.skyTop.withValues(alpha: 0),
          ],
          stops: const [0, .6, 1],
        ),
      ),
      child: PageWidth(
        child: Row(
          children: [
            Image.asset(
              'assets/images/mark.png',
              width: 32,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'MoneyQuest',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.2),
                style: T.heading.copyWith(
                  color: pal.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            StatPill(
              icon: CupertinoIcons.flame_fill,
              value: game.dayStreak,
              label: '${plural(game.dayStreak, 'day')} in a row',
              dim: !game.playedToday,
            ),
            const SizedBox(width: 8),
            StatPill(
              icon: CupertinoIcons.money_dollar_circle_fill,
              value: game.coins,
              label: plural(game.coins, 'coin'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number in a glass capsule
class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.dim = false,
  });

  final IconData icon;
  final int value;
  final String label;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Glass(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: dim ? pal.muted : pal.accent),
              const SizedBox(width: 5),
              Text(
                '$value',
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
                style: T.label.copyWith(
                  color: pal.ink,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Scroll view shared by the tab pages
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.name, required this.children});

  final String name;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    key: PageStorageKey(name),
    padding: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + 58,
      bottom: MediaQuery.paddingOf(context).bottom + 28,
    ),
    children: [for (final child in children) PageWidth(child: child)],
  );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, this.subtitle, {super.key});

  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 6, 2, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: T.title.copyWith(color: context.pal.ink)),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: T.body.copyWith(color: context.pal.muted)),
      ],
    ),
  );
}
