/// iOS 26 controls, as cupertino_native_better asks for them. Sizes come from
/// photos of Apple's simulator and a Figma iOS kit; see the README.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'glass.dart';
import 'host.dart';
import 'symbols.dart';

enum Phase { down, move, up, cancel }

const systemBlue = Color(0xFF0088FF);
const systemRed = Color(0xFFFF383C);
const uiFont = 'CupertinoSystemText';

TextStyle ui(double size, FontWeight weight, Color color, {double? height}) =>
    TextStyle(
      inherit: false,
      fontFamily: uiFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      decoration: TextDecoration.none,
      textBaseline: TextBaseline.alphabetic,
    );

Color? argb(Object? v) => v is num ? Color(v.toInt()) : null;
double? number(Object? v) => v is num ? v.toDouble() : null;

/// Symbols Apple draws larger than CupertinoIcons does, from its photos
const _larger = {'book.fill': 1.2, 'gamecontroller.fill': 1.28};

/// An SF Symbol, or the closest drawing there is of it
class Symbol extends StatelessWidget {
  const Symbol(this.name, {super.key, required this.size, required this.color});
  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (name == 'target') {
      return SizedBox.square(
        dimension: size,
        child: Center(
          child: CustomPaint(
            size: Size.square(size * .95),
            painter: _Target(color),
          ),
        ),
      );
    }
    return Icon(
      symbols[name] ?? Icons.crop_square,
      size: size * (_larger[name] ?? 1),
      color: color,
      textDirection: TextDirection.ltr,
    );
  }
}

/// Missing from CupertinoIcons
class _Target extends CustomPainter {
  const _Target(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 20, c = size.center(Offset.zero);
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * k;
    canvas
      ..drawCircle(c, 9 * k, ring)
      ..drawCircle(c, 5.3 * k, ring)
      ..drawCircle(c, 2.3 * k, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Target old) => old.color != color;
}

/// A value that swings to where it is sent
class Spring extends ChangeNotifier {
  Spring(
    TickerProvider vsync, {
    double value = 0,
    double stiffness = 320,
    double damping = 26,
  }) : _spring = SpringDescription(
         mass: 1,
         stiffness: stiffness,
         damping: damping,
       ) {
    _motion = AnimationController.unbounded(vsync: vsync, value: value)
      ..addListener(notifyListeners);
  }

  final SpringDescription _spring;
  late final AnimationController _motion;

  double get value => _motion.value;
  double get velocity => _motion.isAnimating ? _motion.velocity : 0;
  void jump(double to) => _motion.value = to;
  void go(double to) =>
      _motion.animateWith(SpringSimulation(_spring, value, to, velocity));

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}

Widget buildControl(NativeView view) => switch (view.type) {
  'CupertinoNativeButton' => NativeButton(view),
  'CupertinoNativeLiquidGlassContainer' => NativeContainer(view),
  'CupertinoNativeSegmentedControl' => NativeSegments(view),
  'CupertinoNativeTabBar' => NativeTabBar(view),
  'CupertinoNativeSlider' => NativeSlider(view),
  'CupertinoNativeSwitch' => NativeSwitch(view),
  'CNScrollEdgeEffect' => NativeEdge(view),
  _ => _Unknown(view),
};

abstract class Control extends StatefulWidget {
  const Control(this.view, {super.key});
  final NativeView view;
}

abstract class ControlState<T extends Control> extends State<T>
    with TickerProviderStateMixin {
  NativeView get view => widget.view;
  Map<Object?, Object?> get p => view.params;
  Map<Object?, Object?> get style =>
      p['style'] is Map ? p['style']! as Map : const {};
  bool get enabled => p['enabled'] != false;
  bool get dark =>
      p['appearance'] == 'dark' ||
      (p['appearance'] != 'light' && p['isDark'] == true);

  @override
  void initState() {
    super.initState();
    view.control = this;
  }

  @override
  void dispose() {
    if (view.control == this) view.control = null;
    super.dispose();
  }

  void pointer(Phase phase, Offset at) {}

  /// Returns null for methods it doesn't know
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'setEnabled':
        p['enabled'] = args['enabled'];
      case 'setBrightness':
        p['isDark'] = args['isDark'] ?? p['isDark'];
      case 'setStyle':
        p['style'] = {...style, ...args};
      default:
        return null;
    }
    if (mounted) setState(() {});
    return null;
  }

  Widget faded(Widget child, [double to = .5]) =>
      enabled ? child : Opacity(opacity: to, child: child);
}

class _Unknown extends StatelessWidget {
  const _Unknown(this.view);
  final NativeView view;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0x88888888)),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Center(
      child: Text(
        '${view.type.replaceFirst(RegExp('^(CupertinoNative|CN)'), '')} '
        'only shows on a real iPhone',
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: ui(11, FontWeight.w400, const Color(0xFF777777)),
      ),
    ),
  );
}

class NativeButton extends Control {
  const NativeButton(super.view, {super.key});

  @override
  State<NativeButton> createState() => _NativeButtonState();
}

class _NativeButtonState extends ControlState<NativeButton> {
  late final _press = Spring(this, stiffness: 300, damping: 17);
  late final _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    reverseDuration: const Duration(milliseconds: 350),
  );
  Offset _at = Offset.zero;
  DateTime _since = DateTime.now();
  Timer? _off;

  String get _look => '${p['buttonStyle'] ?? ''}'.toLowerCase();
  bool get _strong => _look.contains('prominent');
  bool get _glass => _look.contains('glass') || _strong;
  String? get _title => p['buttonTitle'] as String?;
  String? get _icon => p['buttonIconName'] as String?;
  double get _gap => number(p['imagePadding']) ?? 6;
  double get _pad => _title == null
      ? 0
      : number(p['paddingLeft']) ?? number(p['paddingHorizontal']) ?? 16;
  double get _iconSize => (number(p['buttonIconSize']) ?? 17) * 1.12;

  Color get _ink =>
      argb(dark ? p['labelColorDark'] : p['labelColorLight']) ??
      argb(p['labelColor']) ??
      (_strong
          ? const Color(0xFFFFFFFF)
          : _glass
          ? (dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000))
          : argb(style['tint']) ?? systemBlue);

  TextStyle get _font => ui(
    number(p['labelFontSize']) ?? 17,
    FontWeight.values.firstWhere(
      (w) => w.value == (number(p['labelFontWeight']) ?? 500).round(),
      orElse: () => FontWeight.w500,
    ),
    _ink,
  );

  Map<String, double> _measure(String? title) {
    var width = 2 * _pad, height = 0.0;
    if (title != null) {
      final text = TextPainter(
        text: TextSpan(text: title, style: _font),
        textDirection: TextDirection.ltr,
      )..layout();
      width += text.width;
      height = text.height;
      text.dispose();
    }
    if (_icon != null) {
      width += _iconSize + (title == null ? 0 : _gap);
      height = math.max(height, _iconSize);
    }
    return {
      'width': width.ceilToDouble() + 1,
      'height': math.max(number(p['minHeight']) ?? 44, height),
    };
  }

  @override
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'getIntrinsicSize':
        return _measure(_title);
      case 'measureTitle':
        return _measure(args['title'] as String?);
      case 'setButtonTitle':
        p['buttonTitle'] = args['title'];
      case 'setStyle':
        if (args['tint'] != null || args['clearTint'] == true) {
          p['style'] = {...style, 'tint': args['tint']};
        }
        if (args['buttonStyle'] != null) p['buttonStyle'] = args['buttonStyle'];
      case 'setLabelStyle' || 'setButtonIcon':
        p.addAll(args);
        if (args['clearLabelColor'] == true) p['labelColor'] = null;
      default:
        return super.call(method, args);
    }
    if (mounted) setState(() {});
    return null;
  }

  @override
  void pointer(Phase phase, Offset at) {
    if (!enabled) return;
    if (phase == Phase.down) {
      _off?.cancel();
      _at = at;
      _since = DateTime.now();
      _press.go(1);
      _glow.forward();
      return;
    }
    if (phase == Phase.move) return;
    final held = DateTime.now().difference(_since);
    _off = Timer(const Duration(milliseconds: 130) - held, () {
      if (!mounted) return;
      _press.go(0);
      _glow.reverse();
    });
    if (phase == Phase.up) view.send('pressed');
  }

  @override
  void dispose() {
    _off?.cancel();
    _press.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = _icon == null
        ? null
        : Symbol(
            _icon!,
            size: _iconSize,
            color: argb(p['buttonIconColor']) ?? _ink,
          );
    final place = '${p['imagePlacement']}';
    final parts = [
      ?icon,
      if (_title != null)
        Flexible(
          child: Text(
            _title!,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
            style: _font,
          ),
        ),
    ];
    final stacked = place == 'top' || place == 'bottom';
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: _pad),
      child: Flex(
        direction: stacked ? Axis.vertical : Axis.horizontal,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: _gap,
        textDirection: TextDirection.ltr,
        children: place == 'trailing' || place == 'bottom'
            ? parts.reversed.toList()
            : parts,
      ),
    );
    // Fades with the glass instead of around it: an Opacity widget would cut
    // the glass off from the page
    final alpha = enabled ? 1.0 : .4;
    return LayoutBuilder(
      builder: (context, box) => ListenableBuilder(
        listenable: Listenable.merge([_press, _glow]),
        builder: (context, child) => Transform.scale(
          scale:
              1 +
              math.min(.12, 5 / math.max(44, box.maxWidth) + .015) *
                  _press.value,
          child: _glass
              ? GlassPane(
                  look: GlassLook(
                    dark: dark,
                    tint: _strong ? argb(style['tint']) ?? systemBlue : null,
                    clear: _look.contains('clear'),
                    radius: number(p['borderRadius']) ?? 999,
                    glowAt: _at,
                    glow: _glow.value,
                    opacity: alpha,
                  ),
                  child: child,
                )
              : child,
        ),
        child: faded(content, .4),
      ),
    );
  }
}

class NativeContainer extends Control {
  const NativeContainer(super.view, {super.key});

  @override
  State<NativeContainer> createState() => _NativeContainerState();
}

class _NativeContainerState extends ControlState<NativeContainer> {
  @override
  FutureOr<Object?> call(String method, Map args) {
    if (method != 'updateConfig') return super.call(method, args);
    setState(() => p.addAll({'tint': null, ...args}));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final inset = number(p['inset']) ?? 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        number(p['insetLeft']) ?? inset,
        inset,
        number(p['insetRight']) ?? inset,
        inset,
      ),
      child: GlassPane(
        look: GlassLook(
          dark: dark,
          tint: argb(p['tint']),
          clear: p['effect'] == 'clear',
          radius: p['shape'] == 'rect' ? number(p['cornerRadius']) ?? 0 : 999,
        ),
      ),
    );
  }
}

/// Where the cells of a [_SlidingState] are
class _Cells {
  const _Cells(this.box, this.count, {required this.grow, this.extra = 0});
  final Rect box;
  final int count;

  /// How far the glass swells past a cell while held
  final double grow;

  /// How much wider the highlight is than a cell
  final double extra;

  double get cell => box.width / count;
  double get width => cell + extra;
  double get step => count < 2 ? 0 : (box.width - width) / (count - 1);
  int at(double x) =>
      ((x - box.left) / cell).floor().clamp(0, count - 1).toInt();
  double near(double x) =>
      ((x - box.left) / cell - .5).clamp(0, count - 1).toDouble();
}

/// A row of cells with a highlight that lifts off as clear glass while held.
/// Segmented controls and tab bars both work this way.
abstract class _SlidingState<T extends Control> extends ControlState<T> {
  late final x = Spring(this, value: selected.toDouble());
  late final lift = Spring(this, stiffness: 420, damping: 28);
  late final motion = Listenable.merge([x, lift]);
  bool held = false;
  Timer? _off;
  Size size = Size.zero;

  int get selected => (p['selectedIndex'] as num? ?? 0).toInt();
  List<String> get labels => [
    for (final l in p['labels'] as List? ?? const []) '$l',
  ];
  _Cells get cells;

  @override
  void dispose() {
    _off?.cancel();
    x.dispose();
    lift.dispose();
    super.dispose();
  }

  @override
  void pointer(Phase phase, Offset at) {
    if (!enabled) return;
    switch (phase) {
      case Phase.down:
        _off?.cancel();
        held = true;
        lift.go(1);
        x.go(cells.at(at.dx).toDouble());
      case Phase.move:
        if (held) x.go(cells.near(at.dx));
      case Phase.up:
        final i = cells.at(at.dx);
        x.go(i.toDouble());
        _off = Timer(const Duration(milliseconds: 260), _letGo);
        setState(() => p['selectedIndex'] = i);
        view.send('valueChanged', {'index': i});
      case Phase.cancel:
        x.go(selected.toDouble());
        _letGo();
    }
  }

  void _letGo() {
    if (!mounted) return;
    held = false;
    lift.go(0);
  }

  @override
  FutureOr<Object?> call(String method, Map args) {
    if (method != 'setSelectedIndex') return super.call(method, args);
    final i = (args['index'] as num).toInt();
    if (i != selected) {
      x.go(i.toDouble());
      setState(() => p['selectedIndex'] = i);
    }
    return null;
  }

  Rect _spot(double grow) {
    final c = cells;
    final squash =
        (x.velocity.abs() * c.step / 2600).clamp(0.0, .14) *
        lift.value.clamp(0, 1);
    return Rect.fromCenter(
      center: Offset(
        c.box.left + x.value * c.step + c.width / 2,
        c.box.center.dy,
      ),
      width: math.max(1, (c.width + 2 * grow) * (1 + squash)),
      height: math.max(1, (c.box.height + 2 * grow) * (1 - squash)),
    );
  }

  Widget highlight(Color color, {List<BoxShadow>? shadow}) => ListenableBuilder(
    listenable: motion,
    builder: (context, _) {
      final alpha = (1 - lift.value).clamp(0.0, 1.0);
      return Positioned.fromRect(
        rect: _spot(0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: color.a * alpha),
            borderRadius: BorderRadius.circular(99),
            boxShadow: alpha < 1 ? null : shadow,
          ),
        ),
      );
    },
  );

  Widget lens({
    required double edge,
    required double power,
    required double zoom,
  }) => ListenableBuilder(
    listenable: motion,
    builder: (context, _) {
      final g = lift.value.clamp(0.0, 1.2);
      if (g < .01) return const SizedBox.shrink();
      return Positioned.fromRect(
        rect: _spot(g * cells.grow),
        child: GlassPane(
          look: GlassLook(
            clear: true,
            dark: dark,
            edge: edge,
            power: power,
            zoom: zoom,
            opacity: math.min(1, g * 1.6),
          ),
        ),
      );
    },
  );
}

class NativeSegments extends Control {
  const NativeSegments(super.view, {super.key});

  @override
  State<NativeSegments> createState() => _NativeSegmentsState();
}

class _NativeSegmentsState extends _SlidingState<NativeSegments> {
  @override
  _Cells get cells =>
      _Cells((Offset.zero & size).deflate(2), labels.length, grow: 5);

  TextStyle _font(bool on) => ui(
    13,
    on ? FontWeight.w600 : FontWeight.w500,
    dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
  );

  @override
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'getIntrinsicSize':
        var widest = 0.0;
        for (final l in labels) {
          final t = TextPainter(
            text: TextSpan(text: l, style: _font(true)),
            textDirection: TextDirection.ltr,
          )..layout();
          widest = math.max(widest, t.width);
          t.dispose();
        }
        return {'width': (widest + 24) * labels.length, 'height': 32.0};
      case 'setItems' when args['labels'] is List:
        setState(() => p['labels'] = args['labels']);
        return null;
    }
    return super.call(method, args);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      size = box.biggest;
      return faded(
        Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0x3D767680)
                      : const Color(0x1F767680),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            highlight(
              argb(style['tint']) ??
                  (dark ? const Color(0xFF6C6C71) : const Color(0xFFFFFFFF)),
            ),
            for (final (i, label) in labels.indexed)
              Positioned(
                left: 2 + i * cells.cell,
                width: cells.cell,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: _font(i == selected),
                  ),
                ),
              ),
            lens(edge: 10, power: 8, zoom: .06),
          ],
        ),
      );
    },
  );
}

class NativeTabBar extends Control {
  const NativeTabBar(super.view, {super.key});

  @override
  State<NativeTabBar> createState() => _NativeTabBarState();
}

class _NativeTabBarState extends _SlidingState<NativeTabBar> {
  Offset _at = Offset.zero;

  // Measured from Apple's simulator, iOS 26: an 83 point view with a 62 point
  // capsule at its top, 21 points from the sides
  Rect get _bar {
    final w = math.min(size.width - 42, labels.length * 96.0);
    return Rect.fromLTWH((size.width - w) / 2, 0, math.max(1, w), 62);
  }

  @override
  _Cells get cells =>
      _Cells(_bar.deflate(4), labels.length, grow: 8, extra: 4.6);

  @override
  void pointer(Phase phase, Offset at) {
    _at = at - _bar.topLeft;
    super.pointer(phase, at);
  }

  @override
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'getIntrinsicSize':
        return {'width': size.width, 'height': 83.0};
      case 'setBadges':
        setState(() => p['badges'] = args['badges']);
        return null;
    }
    return super.call(method, args);
  }

  Widget _cell(int i, bool on) {
    final symbol = (p['sfSymbols'] as List?)?.elementAtOrNull(i);
    final size = number((p['sfSymbolSizes'] as List?)?.elementAtOrNull(i));
    final badge = '${(p['badges'] as List?)?.elementAtOrNull(i) ?? ''}';
    final color = on
        ? argb(style['tint']) ?? systemBlue
        : dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF1A1A1C);
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 1,
          children: [
            SizedBox(
              height: 27,
              child: Center(
                child: Symbol(
                  '$symbol',
                  size: (size ?? 24) * 1.4,
                  color: color,
                ),
              ),
            ),
            Text(
              labels[i],
              maxLines: 1,
              softWrap: false,
              textScaler: TextScaler.noScaling,
              style: ui(
                10.5,
                on ? FontWeight.w600 : FontWeight.w500,
                color,
                height: 1.25,
              ),
            ),
          ],
        ),
        if (badge.isNotEmpty)
          Positioned(
            top: 4,
            left: cells.width / 2 + 5,
            child: Container(
              height: 17,
              constraints: const BoxConstraints(minWidth: 17),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: systemRed,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                badge,
                textScaler: TextScaler.noScaling,
                style: ui(11, FontWeight.w500, const Color(0xFFFFFFFF)),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      size = box.biggest;
      final bar = _bar, c = cells;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          ListenableBuilder(
            listenable: lift,
            builder: (context, _) => Positioned.fromRect(
              rect: bar,
              child: GlassPane(
                look: GlassLook(
                  dark: dark,
                  edge: 24,
                  power: 34,
                  shadow: .12,
                  glowAt: _at,
                  glow: lift.value.clamp(0, 1),
                ),
              ),
            ),
          ),
          highlight(dark ? const Color(0x1FFFFFFF) : const Color(0x2B787880)),
          for (var i = 0; i < c.count; i++)
            Positioned(
              left: c.box.left + i * c.step,
              width: c.width,
              top: 0,
              height: 62,
              child: ListenableBuilder(
                listenable: motion,
                builder: (context, _) =>
                    _cell(i, i == (held ? x.value.round() : selected)),
              ),
            ),
          lens(edge: 15, power: 11, zoom: .1),
        ],
      );
    },
  );
}

class NativeSlider extends Control {
  const NativeSlider(super.view, {super.key});

  @override
  State<NativeSlider> createState() => _NativeSliderState();
}

class _NativeSliderState extends ControlState<NativeSlider> {
  late final _lift = Spring(this, stiffness: 420, damping: 26);
  bool _held = false;
  double _from = 0, _width = 1;

  double get _min => number(p['min']) ?? 0;
  double get _max => number(p['max']) ?? 1;
  double get _value => number(p['value']) ?? 0;
  double get _part =>
      _max == _min ? 0 : ((_value - _min) / (_max - _min)).clamp(0.0, 1.0);

  @override
  void dispose() {
    _lift.dispose();
    super.dispose();
  }

  @override
  void pointer(Phase phase, Offset at) {
    if (!enabled) return;
    final room = _width - 42, now = _part * room;
    if (phase == Phase.down) {
      if ((at.dx - 21 - now).abs() > 34 && p['seekOnTap'] != true) return;
      _from = at.dx - now;
      _held = true;
      _lift.go(1);
      view.send('changeStart', {'value': _value});
    } else if (!_held) {
      return;
    } else if (phase == Phase.move) {
      var v = _min + ((at.dx - _from) / room).clamp(0.0, 1.0) * (_max - _min);
      final step = number(p['step']) ?? 0;
      if (step > 0) {
        v = (_min + ((v - _min) / step).round() * step).clamp(_min, _max);
      }
      if (v != _value) {
        setState(() => p['value'] = v);
        view.send('valueChanged', {'value': v});
      }
    } else {
      _held = false;
      _lift.go(0);
      view.send('changeEnd', {'value': _value});
    }
  }

  @override
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'setValue':
        p['value'] = args['value'];
      case 'setRange':
        p['min'] = args['min'];
        p['max'] = args['max'];
      case 'setStep':
        p['step'] = args['step'];
      default:
        return super.call(method, args);
    }
    if (mounted) setState(() {});
    return null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _width = box.maxWidth;
      final mid = box.maxHeight / 2, x = 2 + _part * (_width - 42);
      return ListenableBuilder(
        listenable: _lift,
        builder: (context, _) {
          final g = _lift.value.clamp(0.0, 1.2), k = .66 + .34 * g;
          return faded(
            Stack(
              clipBehavior: Clip.none,
              children: [
                _track(
                  _width - 4,
                  mid,
                  argb(style['trackBackgroundTint']) ??
                      (dark
                          ? const Color(0x52787880)
                          : const Color(0x33787880)),
                ),
                _track(x + 17, mid, argb(style['trackTint']) ?? systemBlue),
                _Knob(x: x, y: mid - 12, width: 38, alpha: 1 - g),
                if (g > .01)
                  Positioned.fromRect(
                    rect: Rect.fromCenter(
                      center: Offset(x + 19, mid),
                      width: 58 * k,
                      height: 38 * k,
                    ),
                    child: GlassPane(
                      look: GlassLook(
                        clear: true,
                        dark: dark,
                        edge: 9,
                        power: 7,
                        zoom: .05,
                        opacity: math.min(1, g * 1.6),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
    },
  );

  Widget _track(double width, double mid, Color color) => Positioned(
    left: 2,
    top: mid - 3,
    width: math.max(0, width),
    height: 6,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    ),
  );
}

class _Knob extends StatelessWidget {
  const _Knob({
    required this.x,
    required this.y,
    required this.width,
    this.alpha = 1,
  });
  final double x, y, width, alpha;

  @override
  Widget build(BuildContext context) {
    final a = alpha.clamp(0.0, 1.0);
    return Positioned(
      left: x,
      top: y,
      width: width,
      height: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.fromRGBO(255, 255, 255, a),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, .12 * a),
              offset: const Offset(0, .5),
              blurRadius: 4,
            ),
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, .12 * a),
              offset: const Offset(0, 6),
              blurRadius: 13,
            ),
          ],
        ),
      ),
    );
  }
}

class NativeSwitch extends Control {
  const NativeSwitch(super.view, {super.key});

  @override
  State<NativeSwitch> createState() => _NativeSwitchState();
}

class _NativeSwitchState extends ControlState<NativeSwitch> {
  late final _x = Spring(this, value: _on ? 1 : 0);
  bool get _on => p['value'] == true;

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  void _set(bool on) {
    setState(() => p['value'] = on);
    _x.go(on ? 1 : 0);
  }

  @override
  void pointer(Phase phase, Offset at) {
    if (phase != Phase.up || !enabled) return;
    _set(!_on);
    view.send('valueChanged', {'value': _on});
  }

  @override
  FutureOr<Object?> call(String method, Map args) {
    switch (method) {
      case 'setValue':
        _set(args['value'] == true);
        return null;
      case 'getIntrinsicSize':
        return {'width': 64.0, 'height': 28.0};
    }
    return super.call(method, args);
  }

  @override
  Widget build(BuildContext context) => faded(
    Center(
      child: SizedBox(
        width: 64,
        height: 28,
        child: ListenableBuilder(
          listenable: _x,
          builder: (context, _) => Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Color.lerp(
                      dark ? const Color(0x52787880) : const Color(0x4D3C3C43),
                      argb(style['tint']) ?? const Color(0xFF34C759),
                      _x.value.clamp(0, 1),
                    ),
                  ),
                ),
              ),
              _Knob(x: 2 + _x.value * 21, y: 2, width: 39),
            ],
          ),
        ),
      ),
    ),
  );
}

class NativeEdge extends Control {
  const NativeEdge(super.view, {super.key});

  @override
  State<NativeEdge> createState() => _NativeEdgeState();
}

class _NativeEdgeState extends ControlState<NativeEdge> {
  @override
  FutureOr<Object?> call(String method, Map args) {
    if (method == 'update') setState(() => p.addAll(args));
    return null;
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    duration: const Duration(milliseconds: 250),
    tween: Tween<double>(end: (number(p['underneath']) ?? 1) > 0 ? 1 : 0),
    builder: (context, opacity, _) => EdgeBlur(
      top: p['edge'] == 'top',
      band: number(p['band']) ?? 50,
      color: argb(p['color']) ?? const Color(0xFFFFFFFF),
      opacity: opacity,
    ),
  );
}
