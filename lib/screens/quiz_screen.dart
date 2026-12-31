/// A quiz on one topic, the daily challenge, or a mix of everything
library;

import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

/// A question with its answers in a fresh order
class _Asked {
  _Asked(this.question)
    : order = List.generate(question.options.length, (i) => i) {
    // "Both A and C" only makes sense in the original order
    if (!question.options.any((o) => o.startsWith('Both '))) order.shuffle();
  }

  final Question question;
  final List<int> order;
  final Set<int> hidden = {};
  int? picked;

  bool get answered => picked != null;
  bool get right => picked == question.correctAnswerIndex;
}

class QuizScreen extends StatefulWidget {
  const QuizScreen({
    super.key,
    required this.title,
    required this.questions,
    this.daily = false,
  });

  final String title;
  final List<Question> questions;

  /// Double coins, once a day
  final bool daily;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<_Asked> _quiz = _deal();
  final _scroll = ScrollController();
  int _index = 0;
  int _coins = 0;
  bool _finished = false;

  _Asked get _now => _quiz[_index];
  int get _score => _quiz.where((q) => q.right).length;

  List<_Asked> _deal() =>
      ([...widget.questions]..shuffle()).map(_Asked.new).toList();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _pick(int option) {
    if (_now.answered) return;
    final game = context.read<GameState>();
    setState(() => _now.picked = option);
    if (_now.right) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    _coins += game.answer(
      _now.question,
      correct: _now.right,
      multiplier: widget.daily && !game.dailyDone ? 2 : 1,
    );
    showNewBadges(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _hint() {
    if (_now.answered || _now.hidden.isNotEmpty) return;
    if (!context.read<GameState>().useHint()) {
      showNote(
        context,
        'No hints left. Get more in the shop.',
        icon: CupertinoIcons.lightbulb,
      );
      return;
    }
    HapticFeedback.lightImpact();
    final wrong = [
      for (var i = 0; i < _now.question.options.length; i++)
        if (i != _now.question.correctAnswerIndex) i,
    ]..shuffle(Random());
    setState(() => _now.hidden.addAll(wrong.take(2)));
  }

  void _next() {
    if (_index < _quiz.length - 1) {
      setState(() => _index++);
      _scroll.jumpTo(0);
      return;
    }
    context.read<GameState>().finishQuiz(
      score: _score,
      total: _quiz.length,
      daily: widget.daily,
    );
    showNewBadges(context);
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) =>
      _finished ? _results(context) : _question(context);

  Widget _question(BuildContext context) {
    final pal = context.pal;
    final game = context.watch<GameState>();
    final asked = _now;
    return Backdrop(
      child: SafeArea(
        child: Column(
          children: [
            PageBar(
              title: widget.title,
              trailing: GlassButton(
                label: '50/50 (${game.hints})',
                icon: CupertinoIcons.lightbulb_fill,
                symbol: 'lightbulb.fill',
                prominent: false,
                compact: true,
                onPressed: asked.answered || asked.hidden.isNotEmpty
                    ? null
                    : _hint,
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ProgressBar(
                  (_index + (asked.answered ? 1 : 0)) / _quiz.length,
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  PageWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Question ${_index + 1} of ${_quiz.length}',
                                style: T.small.copyWith(color: pal.muted),
                              ),
                            ),
                            if (game.answerStreak >= 2)
                              Text(
                                '${game.answerStreak} right in a row',
                                style: T.small.copyWith(
                                  color: pal.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          asked.question.question,
                          style: T.heading.copyWith(
                            fontSize: 21,
                            color: pal.ink,
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final option in asked.order)
                          _Option(
                            text: asked.question.options[option],
                            state: _stateOf(asked, option),
                            onTap: () => _pick(option),
                          ),
                        if (asked.answered)
                          _Feedback(asked: asked, coins: _coinsForLast),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 14),
                child: GlassButton(
                  label: _index == _quiz.length - 1
                      ? 'See your score'
                      : 'Next question',
                  onPressed: asked.answered ? _next : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int get _coinsForLast => GameState.coinsPerCorrect * (widget.daily ? 2 : 1);

  _OptionState _stateOf(_Asked asked, int option) {
    if (asked.hidden.contains(option)) return _OptionState.hidden;
    if (!asked.answered) return _OptionState.open;
    if (option == asked.question.correctAnswerIndex) return _OptionState.right;
    return option == asked.picked ? _OptionState.wrong : _OptionState.faded;
  }

  Widget _results(BuildContext context) {
    final pal = context.pal;
    final share = _score / _quiz.length;
    final message = share == 1
        ? 'Perfect score. You are a money master!'
        : share >= .8
        ? 'Great job. You know this well.'
        : share >= .6
        ? 'Good effort. One more round and you have it.'
        : 'Keep going. Every try teaches you something.';
    final missed = _quiz.where((q) => !q.right).toList();
    return Stack(
      children: [
        QuestPage(
          title: widget.title,
          bottom: Row(
            children: [
              if (!widget.daily) ...[
                Expanded(
                  child: GlassButton(
                    label: 'Try again',
                    prominent: false,
                    onPressed: () => setState(() {
                      _quiz = _deal();
                      _index = 0;
                      _coins = 0;
                      _finished = false;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: GlassButton(
                  label: 'Done',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
          children: [
            const SizedBox(height: 14),
            Center(
              child: ProgressRing(
                value: share,
                size: 156,
                stroke: 14,
                child: Text(
                  '$_score/${_quiz.length}',
                  textScaler: TextScaler.noScaling,
                  style: T.title.copyWith(fontSize: 38, color: pal.ink),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: T.heading.copyWith(color: pal.ink),
            ),
            const SizedBox(height: 8),
            Center(child: CoinText('+$_coins coins', size: 17)),
            if (missed.isNotEmpty) ...[
              const SectionTitle('Worth another look'),
              for (final item in missed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: QuestCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.question.question,
                          style: T.label.copyWith(color: pal.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.question.options[item
                              .question
                              .correctAnswerIndex],
                          style: T.body.copyWith(
                            color: pal.good,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
        if (share >= .8) const Positioned.fill(child: Confetti()),
      ],
    );
  }
}

enum _OptionState { open, right, wrong, faded, hidden }

class _Option extends StatelessWidget {
  const _Option({required this.text, required this.state, required this.onTap});

  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final color = switch (state) {
      _OptionState.right => pal.good,
      _OptionState.wrong => pal.bad,
      _ => null,
    };
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: color == null
            ? pal.card
            : Color.alphaBlend(color.withValues(alpha: .13), pal.card),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color ?? pal.line,
          width: color == null ? 1 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: T.label.copyWith(
                color: pal.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (color != null) ...[
            const SizedBox(width: 8),
            Icon(
              state == _OptionState.right
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.xmark_circle_fill,
              size: 22,
              color: color,
              semanticLabel: state == _OptionState.right
                  ? 'Right answer'
                  : 'Wrong answer',
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: switch (state) {
          _OptionState.hidden => .25,
          _OptionState.faded => .6,
          _ => 1,
        },
        child: state == _OptionState.open
            ? Pressable(onTap: onTap, child: box)
            : box,
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.asked, required this.coins});

  final _Asked asked;
  final int coins;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final color = asked.right ? pal.good : pal.bad;
    return Semantics(
      liveRegion: true,
      child: QuestCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    asked.right ? 'Correct!' : 'Not quite',
                    style: T.heading.copyWith(color: color),
                  ),
                ),
                if (asked.right) CoinText('+$coins', size: 15),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              asked.question.explanation,
              style: T.body.copyWith(color: pal.ink),
            ),
          ],
        ),
      ),
    );
  }
}
