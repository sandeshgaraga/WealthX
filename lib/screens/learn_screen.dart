/// Learn tab: today's challenge and every topic
library;

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../data/sample_data.dart';
import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'flashcards_screen.dart';
import 'quiz_screen.dart';
import 'shell.dart';

const _white = Color(0xFFFFFFFF);

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    final done = sampleTopics.where((t) => game.topicProgress(t) >= 1).length;
    return TabPage(
      name: 'learn',
      children: [
        PageTitle(
          game.name.isEmpty ? 'Welcome back' : 'Hi, ${game.name}',
          game.todayXp >= GameState.dailyXpTarget
              ? 'You hit today\'s target. Nice work.'
              : 'Earn ${GameState.dailyXpTarget - game.todayXp} more XP to hit today\'s target.',
        ),
        const DailyCard(),
        const SizedBox(height: 10),
        QuestCard(
          child: Row(
            children: [
              ProgressRing(
                value: game.levelProgress,
                size: 50,
                stroke: 6,
                child: Text(
                  '${game.level}',
                  style: T.heading.copyWith(color: pal.ink),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.levelName,
                      style: T.label.copyWith(color: pal.ink),
                    ),
                    Text(
                      '${game.xpToNextLevel} XP to level ${game.level + 1}',
                      style: T.small.copyWith(color: pal.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionTitle(
          'Topics',
          trailing: Text(
            '$done of ${sampleTopics.length} finished',
            style: T.small.copyWith(color: pal.muted),
          ),
        ),
        CardGrid(
          children: [for (final topic in sampleTopics) _TopicCard(topic)],
        ),
      ],
    );
  }
}

class DailyCard extends StatelessWidget {
  const DailyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final done = game.dailyDone;
    return HeroCard(
      onTap: done
          ? null
          : () => openPage(
              context,
              QuizScreen(
                title: 'Daily challenge',
                questions: game.dailyQuestions(),
                daily: true,
              ),
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily challenge',
                  style: T.heading.copyWith(color: _white),
                ),
                const SizedBox(height: 4),
                Text(
                  done
                      ? 'Done for today. A new one unlocks tomorrow.'
                      : 'Five mixed questions, double coins.',
                  style: T.body.copyWith(color: const Color(0xFFDCF1FF)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: _white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              done
                  ? CupertinoIcons.checkmark_alt
                  : CupertinoIcons.play_arrow_solid,
              color: context.pal.hero[1],
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard(this.topic);

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final progress = context.watch<GameState>().topicProgress(topic);
    return QuestCard(
      onTap: () => openPage(context, TopicScreen(topic: topic)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconTile(topic.icon, size: 38),
              if (progress >= 1)
                Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  size: 20,
                  color: pal.good,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(topic.title, style: T.label.copyWith(color: pal.ink)),
          const SizedBox(height: 2),
          Text(topic.description, style: T.small.copyWith(color: pal.muted)),
          const Spacer(),
          const SizedBox(height: 12),
          ProgressBar(progress),
        ],
      ),
    );
  }
}

/// One topic: its key terms, flash cards and quiz
class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});

  final Topic topic;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    final progress = game.topicProgress(topic);
    final right = topic.questions
        .where((q) => game.mastered.contains(q.id))
        .length;
    return QuestPage(
      title: topic.title,
      bottom: Row(
        children: [
          Expanded(
            child: GlassButton(
              label: 'Flash cards',
              icon: CupertinoIcons.rectangle_on_rectangle_angled,
              symbol: 'rectangle.on.rectangle.angled',
              prominent: false,
              onPressed: () =>
                  openPage(context, FlashCardsScreen(topic: topic)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GlassButton(
              label: 'Take the quiz',
              icon: CupertinoIcons.play_arrow_solid,
              symbol: 'play.fill',
              onPressed: () => openPage(
                context,
                QuizScreen(title: topic.title, questions: topic.questions),
              ),
            ),
          ),
        ],
      ),
      children: [
        HeroCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.description,
                      style: T.label.copyWith(color: _white, fontSize: 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$right of ${topic.questions.length} questions right so far',
                      style: T.small.copyWith(color: const Color(0xFFDCF1FF)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              ProgressRing(
                value: progress,
                color: _white,
                track: const Color(0x40FFFFFF),
                child: Text(
                  '${(progress * 100).round()}%',
                  textScaler: TextScaler.noScaling,
                  style: T.label.copyWith(color: _white),
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Key terms'),
        for (final card in topic.flashCards)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: QuestCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.term, style: T.label.copyWith(color: pal.ink)),
                  const SizedBox(height: 3),
                  Text(
                    card.definition,
                    style: T.body.copyWith(color: pal.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
