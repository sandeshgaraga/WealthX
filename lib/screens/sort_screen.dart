/// Need or Want: swipe or tap to sort against the clock
library;

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/game_data.dart';
import '../models/models.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

class SortScreen extends StatefulWidget {
  const SortScreen({super.key});

  @override
  State<SortScreen> createState() => _SortScreenState();
}

class _SortScreenState extends State<SortScreen> {
  static const _seconds = 45;

  final List<SortItem> _deck = [];
  Timer? _timer;
  int _left = _seconds;
  int _score = 0;
  int _earned = 0;
  int _count = 0;
  double _drag = 0;
  bool? _lastRight;
  SortItem? _last;
  bool _over = false;

  bool get _running => _timer != null;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _deal() => _deck.addAll([...sortItems]..shuffle());

  void _start() {
    setState(() {
      _left = _seconds;
      _score = 0;
      _count = 0;
      _lastRight = null;
      _over = false;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    });
  }

  void _tick() {
    if (_left > 1) return setState(() => _left--);
    _timer?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _timer = null;
      _left = 0;
      _over = true;
      _drag = 0;
      _earned = context.read<GameState>().finishSort(_score);
    });
    showNewBadges(context);
  }

  void _sort(bool need) {
    if (!_running) return;
    final item = _deck.first;
    final right = item.isNeed == need;
    if (right) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }
    setState(() {
      _last = _deck.removeAt(0);
      _lastRight = right;
      _drag = 0;
      _count++;
      // A miss costs a point, so guessing does not pay
      _score = right ? _score + 1 : (_score > 0 ? _score - 1 : 0);
      if (_deck.length < 3) _deal();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Backdrop(
      child: SafeArea(
        child: Column(
          children: [
            PageBar(
              title: 'Need or Want?',
              trailing: Text(
                '$_score',
                style: T.title.copyWith(color: pal.ink),
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ProgressBar(
                  _left / _seconds,
                  color: _left <= 10 ? pal.bad : null,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 380,
                    maxHeight: 340,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _running ? _card(pal) : _intro(pal),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: _running && _last != null
                  ? Text(
                      '${_last!.name}: ${_last!.isNeed ? 'need' : 'want'}',
                      style: T.label.copyWith(
                        color: _lastRight! ? pal.good : pal.bad,
                      ),
                    )
                  : null,
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _running
                    ? Row(
                        children: [
                          Expanded(
                            child: GlassButton(
                              label: 'Want',
                              icon: CupertinoIcons.arrow_left,
                              symbol: 'arrow.left',
                              prominent: false,
                              onPressed: () => _sort(false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GlassButton(
                              label: 'Need',
                              icon: CupertinoIcons.arrow_right,
                              symbol: 'arrow.right',
                              onPressed: () => _sort(true),
                            ),
                          ),
                        ],
                      )
                    : GlassButton(
                        label: _over ? 'Play again' : 'Start',
                        onPressed: _start,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro(Palette pal) {
    final best = context.read<GameState>().sortBest;
    return QuestCard(
      padding: const EdgeInsets.all(22),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              IconTile(
                _over
                    ? CupertinoIcons.star_fill
                    : CupertinoIcons.arrow_right_arrow_left,
                size: 60,
              ),
              const SizedBox(height: 14),
              Text(
                _over ? 'You scored $_score' : 'Is it a need or a want?',
                textAlign: TextAlign.center,
                style: T.title.copyWith(fontSize: 23, color: pal.ink),
              ),
              const SizedBox(height: 6),
              Text(
                _over
                    ? _score >= best && _score > 0
                          ? 'That is your best round yet.'
                          : 'Your best is $best.'
                    : 'Swipe right for a need, left for a want. You have $_seconds seconds, and a miss costs a point.',
                textAlign: TextAlign.center,
                style: T.body.copyWith(color: pal.muted),
              ),
              if (_over) ...[
                const SizedBox(height: 12),
                CoinText('+$_earned coins', size: 17),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(Palette pal) {
    final item = _deck.first;
    return GestureDetector(
      onHorizontalDragUpdate: (d) => setState(() => _drag += d.delta.dx),
      onHorizontalDragEnd: (d) {
        final throwSpeed = d.primaryVelocity ?? 0;
        if (_drag.abs() > 80 ||
            (throwSpeed.abs() > 600 && throwSpeed * _drag > 0)) {
          _sort(_drag > 0);
        } else {
          setState(() => _drag = 0);
        }
      },
      child: Transform.translate(
        offset: Offset(_drag, 0),
        child: Transform.rotate(
          angle: _drag / 900,
          child: TweenAnimationBuilder<double>(
            key: ValueKey(_count),
            tween: Tween(begin: .9, end: 1),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: HeroCard(
              child: SizedBox.expand(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, size: 74, color: const Color(0xFFFFFFFF)),
                    const SizedBox(height: 18),
                    Text(
                      item.name,
                      textAlign: TextAlign.center,
                      style: T.title.copyWith(color: const Color(0xFFFFFFFF)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
