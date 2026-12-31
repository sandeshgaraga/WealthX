/// Flash cards: tap to flip, swipe for the next one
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
import 'quiz_screen.dart';

class FlashCardsScreen extends StatefulWidget {
  const FlashCardsScreen({super.key, required this.topic});

  final Topic topic;

  @override
  State<FlashCardsScreen> createState() => _FlashCardsScreenState();
}

class _FlashCardsScreenState extends State<FlashCardsScreen> {
  final _pages = PageController(viewportFraction: .9);
  int _index = 0;
  bool _flipped = false;

  List<FlashCard> get _cards => widget.topic.flashCards;
  bool get _last => _index == _cards.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _flip() {
    HapticFeedback.lightImpact();
    setState(() => _flipped = !_flipped);
    if (_flipped) {
      context.read<GameState>().seeCard(_cards[_index]);
      showNewBadges(context);
    }
  }

  void _next() {
    if (!_flipped) return _flip();
    if (!_last) {
      _pages.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute<void>(
        builder: (_) => QuizScreen(
          title: widget.topic.title,
          questions: widget.topic.questions,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Backdrop(
      child: SafeArea(
        child: Column(
          children: [
            PageBar(
              title: widget.topic.title,
              trailing: Text(
                '${_index + 1} of ${_cards.length}',
                style: T.label.copyWith(color: pal.muted),
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ProgressBar((_index + 1) / _cards.length),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 560,
                    maxHeight: 460,
                  ),
                  child: PageView.builder(
                    controller: _pages,
                    onPageChanged: (i) => setState(() {
                      _index = i;
                      _flipped = false;
                    }),
                    itemCount: _cards.length,
                    itemBuilder: (_, i) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 14,
                      ),
                      child: GestureDetector(
                        onTap: _flip,
                        child: _FlipCard(
                          card: _cards[i],
                          flipped: i == _index && _flipped,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: GlassButton(
                  label: !_flipped
                      ? 'Show the meaning'
                      : _last
                      ? 'Take the quiz'
                      : 'Next card',
                  onPressed: _next,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.card, required this.flipped});

  final FlashCard card;
  final bool flipped;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: flipped ? 1 : 0),
      duration: Duration(milliseconds: reduce ? 0 : 420),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final back = t > .5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateY(pi * (back ? t - 1 : t)),
          child: back ? _back(context) : _front(context),
        );
      },
    );
  }

  Widget _front(BuildContext context) => HeroCard(
    child: SizedBox.expand(
      child: _face(
        'Term',
        card.term,
        const Color(0xFFFFFFFF),
        const Color(0xFFDCF1FF),
        T.title.copyWith(fontSize: 30),
      ),
    ),
  );

  Widget _back(BuildContext context) => QuestCard(
    padding: const EdgeInsets.all(18),
    child: SizedBox.expand(
      child: _face(
        'Meaning',
        card.definition,
        context.pal.ink,
        context.pal.muted,
        T.heading,
      ),
    ),
  );

  Widget _face(
    String label,
    String text,
    Color ink,
    Color soft,
    TextStyle style,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: T.small.copyWith(color: soft)),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: style.copyWith(color: ink),
            ),
          ),
        ),
      ),
    ],
  );
}
