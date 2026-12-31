/// Budget Builder: split a month's money and compare it to 50/30/20
library;

import 'dart:math';

import 'package:flutter/cupertino.dart';

import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import 'grower_screen.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  double _income = 400, _needs = 40, _wants = 45;

  double get _savings => 100 - _needs - _wants;

  /// Needs and wants can never add up to more than everything
  void _set({double? needs, double? wants}) => setState(() {
    if (needs != null) {
      _needs = needs;
      _wants = min(_wants, 100 - needs);
    }
    if (wants != null) {
      _wants = wants;
      _needs = min(_needs, 100 - wants);
    }
  });

  (String, String) get _advice {
    if (_savings < 10) {
      return (
        'Almost nothing left to save',
        'Try trimming wants first. Even 10% adds up.',
      );
    }
    if (_needs > 60) {
      return (
        'Needs take most of it',
        'That can happen. Look for one bill you could shrink.',
      );
    }
    if (_wants > 35) {
      return (
        'Wants are running high',
        'Moving a little to savings gets you to your goals sooner.',
      );
    }
    if (_savings >= 20) {
      return (
        'That is a strong plan',
        'You are saving at least 20%, right in line with the rule.',
      );
    }
    return ('Close to the rule', 'Aim for 20% in savings when you can.');
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final colors = [pal.accent, pal.wave.withValues(alpha: .6), pal.good];
    final shares = [_needs, _wants, _savings];
    final (headline, tip) = _advice;
    return QuestPage(
      title: 'Budget Builder',
      children: [
        QuestCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 118,
                child: CustomPaint(
                  painter: RingPainter(
                    [for (var i = 0; i < 3; i++) (shares[i] / 100, colors[i])],
                    pal.soft,
                    18,
                  ),
                  child: Center(
                    child: Text(
                      money(_income),
                      textScaler: TextScaler.noScaling,
                      style: T.heading.copyWith(color: pal.ink),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (final (i, name) in [
                      'Needs',
                      'Wants',
                      'Savings',
                    ].indexed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: LegendRow(
                          color: colors[i],
                          label: name,
                          value: money(_income * shares[i] / 100),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        QuestCard(
          child: Row(
            children: [
              IconTile(
                _savings >= 20 && _wants <= 35 && _needs <= 60
                    ? CupertinoIcons.hand_thumbsup_fill
                    : CupertinoIcons.lightbulb_fill,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(headline, style: T.label.copyWith(color: pal.ink)),
                    Text(tip, style: T.small.copyWith(color: pal.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        QuestCard(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
          child: Column(
            children: [
              GlassSlider(
                label: 'Money each month',
                valueLabel: money(_income),
                value: _income,
                min: 20,
                max: 4000,
                step: 20,
                onChanged: (v) => setState(() => _income = v),
              ),
              GlassSlider(
                label: 'Needs (rule: 50%)',
                valueLabel: '${_needs.round()}%',
                value: _needs,
                min: 0,
                max: 100,
                step: 5,
                color: colors[0],
                onChanged: (v) => _set(needs: v),
              ),
              GlassSlider(
                label: 'Wants (rule: 30%)',
                valueLabel: '${_wants.round()}%',
                value: _wants,
                min: 0,
                max: 100,
                step: 5,
                color: pal.wave,
                onChanged: (v) => _set(wants: v),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LegendRow(
                  color: colors[2],
                  label: 'Left for savings (rule: 20%)',
                  value: '${_savings.round()}%',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
