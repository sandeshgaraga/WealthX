/// Money Grower: what steady saving turns into with compound growth
library;

import 'dart:math';

import 'package:flutter/cupertino.dart';

import '../theme/palette.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

/// Balance at the end of each year, starting with year 0. Growth is added
/// monthly, after that month's deposit is made at the end of the month.
List<double> growth({
  required double start,
  required double monthly,
  required double yearlyRate,
  required int years,
}) {
  final rate = yearlyRate / 100 / 12;
  var balance = start;
  final result = [balance];
  for (var month = 1; month <= years * 12; month++) {
    balance = balance * (1 + rate) + monthly;
    if (month % 12 == 0) result.add(balance);
  }
  return result;
}

class GrowerScreen extends StatefulWidget {
  const GrowerScreen({super.key});

  @override
  State<GrowerScreen> createState() => _GrowerScreenState();
}

class _GrowerScreenState extends State<GrowerScreen> {
  double _start = 100, _monthly = 50, _rate = 7, _years = 20;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final years = _years.round();
    final balances = growth(
      start: _start,
      monthly: _monthly,
      yearlyRate: _rate,
      years: years,
    );
    final total = balances.last;
    final paidIn = _start + _monthly * 12 * years;
    return QuestPage(
      title: 'Money Grower',
      children: [
        QuestCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'After ${plural(years, 'year')} you could have',
                style: T.body.copyWith(color: pal.muted),
              ),
              Text(
                money(total),
                style: T.title.copyWith(fontSize: 36, color: pal.ink),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 150,
                width: double.infinity,
                child: Semantics(
                  label:
                      'Chart: ${money(paidIn)} paid in grows to ${money(total)}',
                  child: CustomPaint(
                    painter: _GrowthPainter(
                      balances,
                      _start,
                      _monthly * 12,
                      pal,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Now', style: T.small.copyWith(color: pal.muted)),
                  Text(
                    'Year $years',
                    style: T.small.copyWith(color: pal.muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LegendRow(
                color: pal.accent,
                label: 'You put in',
                value: money(paidIn),
              ),
              const SizedBox(height: 6),
              LegendRow(
                color: pal.wave.withValues(alpha: .55),
                label: 'Growth',
                value: money(total - paidIn),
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
                label: 'Start with',
                valueLabel: money(_start),
                value: _start,
                min: 0,
                max: 2000,
                step: 50,
                onChanged: (v) => setState(() => _start = v),
              ),
              GlassSlider(
                label: 'Add each month',
                valueLabel: money(_monthly),
                value: _monthly,
                min: 0,
                max: 500,
                step: 5,
                onChanged: (v) => setState(() => _monthly = v),
              ),
              GlassSlider(
                label: 'Growth each year',
                valueLabel: '${_rate.toStringAsFixed(1)}%',
                value: _rate,
                min: 0,
                max: 12,
                step: .5,
                onChanged: (v) => setState(() => _rate = v),
              ),
              GlassSlider(
                label: 'Years',
                valueLabel: '$years',
                value: _years,
                min: 1,
                max: 40,
                step: 1,
                onChanged: (v) => setState(() => _years = v),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text(
            'This is an example, not a promise. Real investments go up and down, and prices rise over time too.',
            style: T.small.copyWith(color: pal.muted),
          ),
        ),
      ],
    );
  }
}

class LegendRow extends StatelessWidget {
  const LegendRow({
    super.key,
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: T.body.copyWith(color: pal.muted)),
        ),
        Text(value, style: T.label.copyWith(color: pal.ink)),
      ],
    );
  }
}

class _GrowthPainter extends CustomPainter {
  _GrowthPainter(this.balances, this.start, this.perYear, this.pal);

  final List<double> balances;
  final double start, perYear;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final top = max(balances.last, 1.0);
    final step = size.width / (balances.length - 1);
    Path area(double Function(int) valueAt) {
      final path = Path()..moveTo(0, size.height);
      for (var i = 0; i < balances.length; i++) {
        path.lineTo(i * step, size.height * (1 - valueAt(i) / top));
      }
      return path
        ..lineTo(size.width, size.height)
        ..close();
    }

    canvas
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      )
      ..drawPath(
        area((i) => balances[i]),
        Paint()..color = pal.wave.withValues(alpha: .55),
      )
      ..drawPath(
        area((i) => min(start + perYear * i, balances[i])),
        Paint()..color = pal.accent,
      );
  }

  @override
  bool shouldRepaint(_GrowthPainter old) => true;
}
