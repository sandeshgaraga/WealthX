/// Me tab: level, week, badges and settings
library;

import 'dart:math';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/game_data.dart';
import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'shell.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    return TabPage(
      name: 'me',
      children: [
        HeroCard(
          child: Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(game.avatarIcon, size: 32, color: pal.hero[1]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.name.isEmpty ? 'Explorer' : game.name,
                      style: T.title.copyWith(
                        fontSize: 22,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                    Text(
                      'Level ${game.level}, ${game.levelName}',
                      style: T.body.copyWith(color: const Color(0xFFDCF1FF)),
                    ),
                    const SizedBox(height: 9),
                    ProgressBar(
                      game.levelProgress,
                      color: const Color(0xFFFFFFFF),
                      track: const Color(0x40FFFFFF),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${game.xpToNextLevel} XP to level ${game.level + 1}',
                      style: T.small.copyWith(color: const Color(0xFFDCF1FF)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        QuestCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This week', style: T.label.copyWith(color: pal.ink)),
              const SizedBox(height: 10),
              _WeekChart(game.week),
            ],
          ),
        ),
        const SizedBox(height: 10),
        QuestCard(
          child: Row(
            children: [
              _stat(pal, '${game.quizzesDone}', 'quizzes'),
              _stat(pal, '${game.mastered.length}', 'questions right'),
              _stat(pal, '${game.bestAnswerStreak}', 'best run'),
              _stat(pal, '${game.bestDayStreak}', 'best streak'),
            ],
          ),
        ),
        SectionTitle(
          'Badges',
          trailing: Text(
            '${game.badges.length} of ${questBadges.length}',
            style: T.small.copyWith(color: pal.muted),
          ),
        ),
        CardGrid(
          minWidth: 100,
          children: [
            for (final b in questBadges)
              _BadgeCard(b, game.badges.contains(b.id)),
          ],
        ),
        const SectionTitle('Settings'),
        QuestCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: T.label.copyWith(color: pal.ink)),
              const SizedBox(height: 8),
              if (game.themeName == 'dark')
                Text(
                  'Midnight is always dark. Pick another theme in the shop to change this.',
                  style: T.small.copyWith(color: pal.muted),
                )
              else
                GlassSegments(
                  labels: const ['Automatic', 'Light', 'Dark'],
                  selected: game.appearance.index,
                  onChanged: (i) =>
                      game.setAppearance(AppearanceMode.values[i]),
                ),
              Container(
                height: 1,
                color: pal.line,
                margin: const EdgeInsets.symmetric(vertical: 14),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your progress stays on this device.',
                      style: T.small.copyWith(color: pal.muted),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GlassButton(
                    label: 'Start over',
                    prominent: false,
                    compact: true,
                    onPressed: () => _reset(context),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        // Long press fills in sample progress for a demo
        GestureDetector(
          onLongPress: () {
            HapticFeedback.heavyImpact();
            game.loadSampleProgress();
            showNote(context, 'Sample progress loaded');
          },
          child: Column(
            children: [
              Image.asset(
                'assets/images/mark.png',
                width: 40,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 6),
              Text(
                'MoneyQuest by CapitalIQ',
                style: T.label.copyWith(color: pal.ink),
              ),
              Text('Version 2.0', style: T.small.copyWith(color: pal.muted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(Palette pal, String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: T.heading.copyWith(color: pal.ink)),
        Text(
          label,
          textAlign: TextAlign.center,
          style: T.small.copyWith(fontSize: 12, color: pal.muted),
        ),
      ],
    ),
  );

  Future<void> _reset(BuildContext context) async {
    final result = await CNAlert.show<bool>(
      context: context,
      title: 'Start over?',
      message:
          'This erases your coins, streak, badges and goals on this device.',
      actions: const [
        CNAlertAction(label: 'Cancel', value: false, isCancel: true),
        CNAlertAction(label: 'Erase', value: true, isDestructive: true),
      ],
    );
    if (result?.value == true && context.mounted) {
      await context.read<GameState>().reset();
    }
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.week);

  final List<(DateTime, int)> week;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final top = max(GameState.dailyXpTarget, week.map((d) => d.$2).reduce(max));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, (day, xp)) in week.indexed)
          Expanded(
            child: Semantics(
              label: '$xp XP',
              child: Column(
                children: [
                  Text(
                    xp == 0 ? '' : '$xp',
                    textScaler: TextScaler.noScaling,
                    style: T.small.copyWith(fontSize: 11, color: pal.muted),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    height: 6 + 58 * xp / top,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: xp == 0
                          ? pal.soft
                          : (i == 6
                                ? pal.accent
                                : pal.wave.withValues(alpha: .6)),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    const [
                      'Mon',
                      'Tue',
                      'Wed',
                      'Thu',
                      'Fri',
                      'Sat',
                      'Sun',
                    ][day.weekday - 1],
                    textScaler: TextScaler.noScaling,
                    style: T.small.copyWith(
                      fontSize: 11,
                      color: i == 6 ? pal.ink : pal.muted,
                      fontWeight: i == 6 ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard(this.badge, this.earned);

  final QuestBadge badge;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Semantics(
      label: earned ? 'Earned' : 'Locked',
      child: QuestCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          children: [
            Opacity(
              opacity: earned ? 1 : .45,
              child: IconTile(badge.icon, size: 42, filled: earned),
            ),
            const SizedBox(height: 8),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: T.small.copyWith(
                color: pal.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              badge.how,
              textAlign: TextAlign.center,
              style: T.small.copyWith(fontSize: 12, color: pal.muted),
            ),
          ],
        ),
      ),
    );
  }
}
