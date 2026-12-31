/// Shared building blocks: page frames, cards, the wave background, confetti
library;

import 'dart:math';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/game_data.dart';
import '../services/game_state.dart';
import '../theme/palette.dart';
import 'glass.dart';

/// Pages stay this narrow on an iPad
const double maxPageWidth = 720;

void openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(CupertinoPageRoute<void>(builder: (_) => page));

String money(num value) {
  final digits = value.round().abs().toString();
  final out = StringBuffer(value < 0 ? '-\$' : '\$');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

void showNote(
  BuildContext context,
  String message, {
  IconData icon = CupertinoIcons.checkmark_circle_fill,
}) {
  final pal = context.pal;
  CNToast.show(
    context: context,
    message: message,
    position: CNToastPosition.top,
    icon: Icon(icon, size: 20, color: pal.accent),
    backgroundColor: pal.card,
    textColor: pal.ink,
  );
}

/// Announces badges earned by whatever just happened
void showNewBadges(BuildContext context) {
  for (final id in context.read<GameState>().takeNewBadges()) {
    final badge = questBadges.firstWhere((b) => b.id == id);
    showNote(context, 'New badge: ${badge.name}', icon: badge.icon);
  }
}

/// The gradient, waves and faint coins behind every page
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: pal.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: _BackdropPainter(pal))),
            child,
          ],
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.pal);

  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.skyTop, pal.skyBottom],
          stops: const [0, .6],
        ).createShader(rect),
    );
    final strength = pal.dark ? .7 : 1.0;
    for (final (x, y, r) in [
      (.88, .13, 46.0),
      (.08, .25, 26.0),
      (.7, .31, 16.0),
    ]) {
      final center = Offset(size.width * x, size.height * y);
      canvas.drawCircle(
        center,
        r,
        Paint()..color = pal.wave.withValues(alpha: .13 * strength),
      );
      canvas.drawCircle(
        center,
        r * .74,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .08
          ..color = pal.wave.withValues(alpha: .22 * strength),
      );
    }
    drawWaves(canvas, size, pal.wave.withValues(alpha: .13 * strength), .74);
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.pal != pal;
}

void drawWaves(Canvas canvas, Size size, Color color, double top) {
  for (var i = 0; i < 3; i++) {
    final y = size.height * (top + i * (1 - top) * .28);
    final swing = size.height * (1 - top) * .2;
    final path = Path()
      ..moveTo(0, y + swing * (i.isEven ? .6 : -.4))
      ..cubicTo(
        size.width * .3,
        y - swing,
        size.width * .55,
        y + swing * 1.6,
        size.width,
        y - swing * (i.isEven ? .2 : -.7),
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}

/// A scrolling page with a Back button, used for everything opened from a tab
class QuestPage extends StatelessWidget {
  const QuestPage({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
    this.bottom,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  /// Pinned under the scrolling content
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Backdrop(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageBar(title: title, trailing: trailing),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  0,
                  8,
                  0,
                  bottom == null
                      ? MediaQuery.paddingOf(context).bottom + 24
                      : 16,
                ),
                children: [
                  for (final child in children) PageWidth(child: child),
                ],
              ),
            ),
            if (bottom != null)
              PageWidth(
                child: Padding(
                  padding: EdgeInsets.only(
                    top: 8,
                    bottom: max(MediaQuery.paddingOf(context).bottom, 16),
                  ),
                  child: bottom,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class PageBar extends StatelessWidget {
  const PageBar({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
    child: Row(
      children: [
        GlassIconButton(
          icon: CupertinoIcons.chevron_left,
          symbol: 'chevron.left',
          semanticLabel: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.heading.copyWith(color: context.pal.ink),
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

/// Centers content and keeps it readable on wide screens
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxPageWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class QuestCard extends StatelessWidget {
  const QuestCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? pal.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.line),
      ),
      child: child,
    );
    return onTap == null ? card : Pressable(onTap: onTap!, child: card);
  }
}

/// Shrinks slightly while held
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    ),
  );
}

/// The blue feature card with waves
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: CustomPaint(
        painter: _HeroPainter(context.pal),
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      ),
    );
    return onTap == null ? card : Pressable(onTap: onTap!, child: card);
  }
}

class _HeroPainter extends CustomPainter {
  _HeroPainter(this.pal);

  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pal.hero,
        ).createShader(rect),
    );
    drawWaves(canvas, size, const Color(0x0DFFFFFF), .45);
  }

  @override
  bool shouldRepaint(_HeroPainter old) => old.pal != pal;
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 40, this.filled = false});

  final IconData icon;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? pal.accent : pal.soft,
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(
        icon,
        size: size * .54,
        color: filled ? pal.onAccent : pal.accent,
      ),
    );
  }
}

class ProgressBar extends StatelessWidget {
  const ProgressBar(
    this.value, {
    super.key,
    this.height = 6,
    this.color,
    this.track,
  });

  final double value;
  final double height;
  final Color? color, track;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Semantics(
      value: '${(value * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: Container(
          height: height,
          color: track ?? pal.soft,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value.clamp(0, 1)),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(
                  color: color ?? pal.accent,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 64,
    this.stroke = 7,
    this.color,
    this.track,
  });

  final double value, size, stroke;
  final Widget child;
  final Color? color, track;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, child) => CustomPaint(
          painter: RingPainter(
            [(v, color ?? pal.accent)],
            track ?? pal.soft,
            stroke,
          ),
          child: Center(child: child),
        ),
        child: child,
      ),
    );
  }
}

/// Draws one or more arcs around a circle. Shares add up to at most 1.
class RingPainter extends CustomPainter {
  RingPainter(this.parts, this.track, this.stroke);

  final List<(double, Color)> parts;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = parts.length == 1 ? StrokeCap.round : StrokeCap.butt;
    canvas.drawArc(rect, 0, 2 * pi, false, paint..color = track);
    var start = -pi / 2;
    for (final (share, color) in parts) {
      if (share <= 0) continue;
      final sweep = 2 * pi * share;
      canvas.drawArc(rect, start, sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(RingPainter old) => true;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: T.heading.copyWith(color: context.pal.ink),
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

/// A coin amount with the coin icon
class CoinText extends StatelessWidget {
  const CoinText(this.text, {super.key, this.color, this.size = 14});

  final String text;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.pal.accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(CupertinoIcons.money_dollar_circle_fill, size: size + 2, color: c),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w700,
            color: c,
          ),
        ),
      ],
    );
  }
}

/// A grid whose cells grow with their text, so large type never overflows
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.minWidth = 160});

  final List<Widget> children;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = max(1, (box.maxWidth + 10) ~/ (minWidth + 10));
      return Column(
        children: [
          for (var row = 0; row < children.length; row += columns)
            Padding(
              padding: EdgeInsets.only(top: row == 0 ? 0 : 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = row; i < row + columns; i++) ...[
                      if (i > row) const SizedBox(width: 10),
                      Expanded(
                        child: i < children.length
                            ? children[i]
                            : const SizedBox(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// One burst of falling coins and paper. Skipped when Reduce Motion is on.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..forward();
  final _bits = List.generate(60, (i) {
    final r = Random(i);
    return (
      r.nextDouble(),
      r.nextDouble() * .35,
      .7 + r.nextDouble() * .6,
      r.nextInt(4),
      r.nextDouble() * 6,
    );
  });

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(_controller, _bits, context.pal),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time, this.bits, this.pal) : super(repaint: time);

  final Animation<double> time;
  final List<(double, double, double, int, double)> bits;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      pal.wave,
      pal.accent,
      pal.hero.first,
      const Color(0xFFFFFFFF),
    ];
    for (final (x, delay, speed, color, spin) in bits) {
      final t = time.value - delay;
      if (t <= 0) continue;
      final y = size.height * (t * speed * 1.7) - 20;
      if (y > size.height) continue;
      canvas
        ..save()
        ..translate(size.width * x + sin(t * 8 + spin) * 14, y)
        ..rotate(spin + t * 7);
      final paint = Paint()..color = colors[color];
      if (color.isEven) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 11,
            height: 11 * cos(t * 9 + spin).abs() + 1,
          ),
          paint,
        );
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 6, height: 11),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
