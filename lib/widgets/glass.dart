/// Liquid Glass controls. On iOS 26 and later these are the system's own glass
/// from cupertino_native_better. Everywhere else a frosted version is drawn, so
/// the app still looks right on a PC, Android or an older iPhone.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';

import '../theme/palette.dart';

// The package's version check throws on the web, except in simulator/, which
// brings its own copy and draws the native views
const _simulator = bool.fromEnvironment('IPHONE_SIM');
bool get _native =>
    (_simulator || !kIsWeb) && PlatformVersion.shouldUseNativeGlass;

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 100});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (_native) {
      return LiquidGlassContainer(
        config: LiquidGlassConfig(
          shape: radius >= 100
              ? CNGlassEffectShape.capsule
              : CNGlassEffectShape.rect,
          cornerRadius: radius >= 100 ? null : radius,
        ),
        child: child,
      );
    }
    final dark = context.pal.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00337C).withValues(alpha: dark ? .3 : .12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: CupertinoColors.white.withValues(alpha: dark ? .18 : .7),
              ),
              color: dark
                  ? CupertinoColors.white.withValues(alpha: .1)
                  : CupertinoColors.white.withValues(alpha: .55),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A capsule button: tinted glass when [prominent], clear glass otherwise
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.symbol,
    this.prominent = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// The icon off iOS 26, and its SF Symbol name on iOS 26
  final IconData? icon;
  final String? symbol;
  final bool prominent;

  /// Shrinks to its label instead of filling the width
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final height = compact ? 38.0 : 50.0;
    final color = prominent ? pal.onAccent : pal.accent;
    if (_native) {
      return CNButton(
        label: label,
        icon: symbol == null
            ? null
            : CNSymbol(symbol!, size: compact ? 14 : 17, color: color),
        enabled: onPressed != null,
        onPressed: onPressed,
        tint: pal.accent,
        config: CNButtonConfig(
          style: prominent ? CNButtonStyle.prominentGlass : CNButtonStyle.glass,
          minHeight: height,
          shrinkWrap: compact,
          padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20),
          imagePadding: 7,
          labelColor: color,
          labelFontSize: compact ? 14 : 16,
          labelFontWeight: FontWeight.w600,
        ),
      );
    }
    final content = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 20, vertical: 6),
      decoration: prominent
          ? BoxDecoration(
              color: pal.accent,
              borderRadius: BorderRadius.circular(100),
            )
          : null,
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 15 : 18, color: color),
            const SizedBox(width: 7),
          ],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: T.label.copyWith(
                color: color,
                fontSize: compact ? 14 : 16,
              ),
            ),
          ),
        ],
      ),
    );
    return Opacity(
      opacity: onPressed == null ? .45 : 1,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        child: prominent ? content : Glass(child: content),
      ),
    );
  }
}

/// A round glass button, such as Back
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.symbol,
    required this.semanticLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String symbol;
  final String semanticLabel;
  final VoidCallback onPressed;

  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    final color = context.pal.ink;
    if (_native) {
      return CNButton.icon(
        icon: CNSymbol(symbol, size: 17, color: color),
        semanticLabel: semanticLabel,
        onPressed: onPressed,
        config: const CNButtonConfig(
          style: CNButtonStyle.glass,
          minHeight: size,
          width: size,
        ),
      );
    }
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: onPressed,
        child: Glass(
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: 19, color: color),
          ),
        ),
      ),
    );
  }
}

class GlassSegments extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    if (_native) {
      return CNSegmentedControl(
        labels: labels,
        selectedIndex: selected,
        onValueChanged: onChanged,
        height: 36,
      );
    }
    final pal = context.pal;
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<int>(
        groupValue: selected,
        backgroundColor: pal.soft,
        thumbColor: pal.accent,
        padding: const EdgeInsets.all(3),
        onValueChanged: (i) => onChanged(i!),
        children: {
          for (final (i, label) in labels.indexed)
            i: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Text(
                label,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: T.small.copyWith(
                  fontWeight: FontWeight.w600,
                  color: i == selected ? pal.onAccent : pal.ink,
                ),
              ),
            ),
        },
      ),
    );
  }
}

/// A labelled native slider
class GlassSlider extends StatelessWidget {
  const GlassSlider({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step,
    this.color,
  });

  final String label;
  final String valueLabel;
  final double value, min, max;
  final double? step;
  final ValueChanged<double> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(label, style: T.small.copyWith(color: pal.muted)),
            ),
            Text(valueLabel, style: T.label.copyWith(color: pal.ink)),
          ],
        ),
        CNSlider(
          value: value,
          min: min,
          max: max,
          step: step,
          color: color ?? pal.accent,
          semanticLabel: label,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class QuestTab {
  const QuestTab(this.label, this.icon, this.symbol);

  final String label;
  final IconData icon;
  final String symbol;
}

/// Holds the tab pages above a floating glass tab bar
class GlassTabScaffold extends StatelessWidget {
  const GlassTabScaffold({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
    required this.body,
  });

  final List<QuestTab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  final Widget body;

  static const _barHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final media = MediaQuery.of(context);
    if (_native) {
      // The system bar is 83 points tall and already leaves room for the home
      // indicator under its glass, so it goes right at the edge of the screen.
      // CNTabScaffold would add the safe area a second time.
      return Stack(
        children: [
          MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                bottom: math.max(media.padding.bottom + 49, 64),
              ),
            ),
            child: body,
          ),
          _fade(pal),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: CNTabBar(
              items: [
                for (final tab in tabs)
                  CNTabBarItem(
                    label: tab.label,
                    icon: CNSymbol(tab.symbol, size: 18),
                  ),
              ],
              currentIndex: index,
              onTap: onTap,
              tint: pal.accent,
              // Full size from the first frame. Left to measure itself, the
              // first bar starts at 50 points and keeps squeezed labels.
              height: 49 + media.padding.bottom,
            ),
          ),
        ],
      );
    }
    // As far from the edge as the system's bar
    final gap = media.padding.bottom > 0 ? 21.0 : 14.0;
    return Stack(
      children: [
        MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(bottom: gap + _barHeight),
          ),
          child: body,
        ),
        _fade(pal),
        Positioned(
          left: 20,
          right: 20,
          bottom: gap,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Glass(
                child: SizedBox(
                  height: _barHeight,
                  child: Row(
                    children: [
                      for (final (i, tab) in tabs.indexed)
                        Expanded(child: _tab(pal, tab, i)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Hides text that would peek out under the bar, in the color the waves have
  /// there
  Widget _fade(Palette pal) {
    var color = pal.skyBottom;
    for (var i = 0; i < 3; i++) {
      color = Color.alphaBlend(
        pal.wave.withValues(alpha: pal.dark ? .09 : .13),
        color,
      );
    }
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 56,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0), color],
              stops: const [0, .65],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(Palette pal, QuestTab tab, int i) {
    final color = i == index ? pal.accent : pal.ink;
    return Semantics(
      selected: i == index,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: Container(
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: i == index ? pal.accent.withValues(alpha: .13) : null,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tab.icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                tab.label,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
