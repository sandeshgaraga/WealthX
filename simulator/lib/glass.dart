/// Liquid Glass, drawn in one pass by shaders/glass.frag
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'device.dart';

abstract final class GlassShaders {
  static late final ui.FragmentProgram glass, edge;

  static Future<void> load() async {
    final [a, b] = await Future.wait([
      ui.FragmentProgram.fromAsset('shaders/glass.frag'),
      ui.FragmentProgram.fromAsset('shaders/edge.frag'),
    ]);
    glass = a;
    edge = b;
  }
}

/// How a piece of glass looks. Sizes are in points.
@immutable
class GlassLook {
  const GlassLook({
    this.radius = 999,
    this.dark = false,
    this.tint,
    this.clear = false,
    this.blur,
    this.edge,
    this.power,
    this.zoom = 0,
    this.shadow = .13,
    this.glowAt = Offset.zero,
    this.glow = 0,
    this.opacity = 1,
  });

  final double radius, zoom, shadow, glow, opacity;
  final double? blur, edge, power;
  final bool dark, clear;
  final Color? tint;
  final Offset glowAt;

  List<Object?> get _all => [
    radius, zoom, shadow, glow, opacity, blur, edge, power, dark, clear, //
    tint, glowAt,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! GlassLook) return false;
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}

/// A piece of glass behind [child]
class GlassPane extends StatelessWidget {
  const GlassPane({super.key, required this.look, this.child});
  final GlassLook look;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: phone,
    builder: (context, child) =>
        _Glass(look: look, setting: phone.look, child: child),
    child: child,
  );
}

class _Glass extends SingleChildRenderObjectWidget {
  const _Glass({required this.look, required this.setting, super.child});
  final GlassLook look;
  final GlassSetting setting;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlass(look, setting);

  @override
  void updateRenderObject(BuildContext context, _RenderGlass renderObject) =>
      renderObject.update(look, setting);
}

class _RenderGlass extends RenderProxyBox {
  _RenderGlass(this._look, this._setting);
  GlassLook _look;
  GlassSetting _setting;
  final _handle = LayerHandle<BehindLayer>();

  void update(GlassLook look, GlassSetting setting) {
    if (look == _look && setting == _setting) return;
    _look = look;
    _setting = setting;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void performLayout() {
    size = constraints.biggest.isFinite ? constraints.biggest : Size.zero;
    if (child != null) {
      child!.layout(BoxConstraints.tight(size));
    } else if (size.isEmpty) {
      size = constraints.smallest;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final rect = offset & size, l = _look, solid = _setting.solid;
    final short = size.shortestSide;
    final radius = math.min(l.radius, short / 2);
    if (l.opacity > 0) {
      _shadow(context.canvas, rect, radius);
      final tint = l.tint;
      final base = l.dark ? const Color(0xFF1C1C20) : const Color(0xFFFFFFFF);
      final thick = solid
          ? .97
          : _setting == GlassSetting.tinted
          ? .82
          : null;
      final (top, bottom) = tint != null
          ? (
              tint.withValues(alpha: tint.a * (solid ? 1 : .88)),
              tint.withValues(alpha: tint.a * (solid ? 1 : .8)),
            )
          : (() {
              final c = base.withValues(
                alpha: l.clear ? .06 : thick ?? (l.dark ? .62 : .56),
              );
              return (c, c);
            })();
      final layer = (_handle.layer ??= BehindLayer(GlassShaders.glass))
        ..rect = rect
        ..blur = l.clear ? l.blur ?? .35 : l.blur ?? (thick != null ? 9 : 3.5)
        ..values = (scale) => [
          radius, l.edge ?? short * .42, //
          solid ? 0 : l.power ?? short * .5, solid ? 0 : l.zoom,
          scale, l.opacity, l.dark ? 1 : 0, l.clear ? 1 : 0,
          top.r, top.g, top.b, top.a, //
          bottom.r, bottom.g, bottom.b, bottom.a,
          l.glowAt.dx, l.glowAt.dy, l.glow, l.clear ? 1.1 : 1.6,
        ];
      context.addLayer(layer);
    }
    super.paint(context, offset);
  }

  void _shadow(Canvas canvas, Rect rect, double radius) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final shadows = _look.clear
        ? _look.dark
              ? const <(double, double, double)>[]
              : const [(.25, 0.0, .6), (.17, 5.0, 9.0)]
        : [(_look.shadow, 8.0, 16.0)];
    if (shadows.isEmpty) return;
    canvas
      ..save()
      // Nothing of the shadow shows through the glass itself
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(60))
          ..addRRect(shape.deflate(.5)),
      );
    for (final (alpha, dy, sigma) in shadows) {
      canvas.drawRRect(
        shape.shift(Offset(0, dy)),
        Paint()
          ..color = Color.fromRGBO(0, 0, 0, alpha * _look.opacity)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }
    canvas.restore();
  }

  @override
  void dispose() {
    _handle.layer = null;
    super.dispose();
  }
}

/// Runs a shader over what has been drawn so far inside [rect]. The shader
/// works in screen pixels, so the place is worked out again for every frame:
/// the page may have moved without this being painted again.
class BehindLayer extends ContainerLayer {
  BehindLayer(ui.FragmentProgram program) : _shader = program.fragmentShader();

  /// Set while a picture of the screen is taken
  static (Layer, double)? capture;

  final ui.FragmentShader _shader;
  Rect rect = Rect.zero;
  double blur = 0;
  List<num> Function(double scale) values = (_) => const [];

  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final chain = <ContainerLayer>[];
    final stop = capture?.$1;
    for (ContainerLayer? l = this; l != null; l = l.parent) {
      chain.add(l);
      if (l == stop) break;
    }
    final matrix = Matrix4.identity();
    if (capture case (_, final ratio)) {
      matrix.scaleByDouble(ratio, ratio, 1, 1);
    }
    for (var i = chain.length - 1; i > 0; i--) {
      if (chain[i] != stop) chain[i].applyTransform(chain[i - 1], matrix);
    }
    final pixels = MatrixUtils.transformRect(matrix, rect);
    final scale = pixels.width / rect.width;
    final view = ui.PlatformDispatcher.instance.views.first.physicalSize;
    if (!scale.isFinite || scale <= 0) return;
    if (capture == null && !pixels.overlaps(Offset.zero & view)) return;
    var i = 2; // the engine fills in the size of what is behind
    for (final v in [pixels.left, pixels.top, pixels.width, pixels.height]) {
      _shader.setFloat(i++, v);
    }
    for (final v in values(scale)) {
      _shader.setFloat(i++, v.toDouble());
    }
    // A wide blur is the engine's. The usual small one is part of the shader,
    // which only touches the glass and not the whole screen.
    final wide = blur > 6;
    _shader.setFloat(i, wide ? 0 : blur * scale);
    final shader = ui.ImageFilter.shader(_shader);
    builder
      ..pushClipRect(rect.inflate(1))
      ..pushBackdropFilter(
        wide
            ? ui.ImageFilter.compose(
                outer: shader,
                inner: ui.ImageFilter.blur(
                  sigmaX: blur,
                  sigmaY: blur,
                  tileMode: TileMode.clamp,
                ),
              )
            : shader,
      )
      ..pop()
      ..pop();
  }

  @override
  void dispose() {
    _shader.dispose();
    super.dispose();
  }
}

/// The soft blur where content scrolls under a bar
class EdgeBlur extends LeafRenderObjectWidget {
  const EdgeBlur({
    super.key,
    required this.top,
    required this.band,
    required this.color,
    required this.opacity,
  });
  final bool top;
  final double band, opacity;
  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEdge()..widget = this;

  @override
  void updateRenderObject(BuildContext context, _RenderEdge renderObject) =>
      renderObject
        ..widget = this
        ..markNeedsPaint();
}

class _RenderEdge extends RenderBox {
  late EdgeBlur widget;
  final _handle = LayerHandle<BehindLayer>();

  @override
  bool get sizedByParent => true;
  @override
  bool get alwaysNeedsCompositing => true;
  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty || widget.opacity <= 0) return;
    final w = widget;
    context.addLayer(
      (_handle.layer ??= BehindLayer(GlassShaders.edge))
        ..rect = offset & size
        ..blur = 3
        ..values = (scale) => [
          scale, w.opacity, w.top ? 1 : 0, w.band, //
          w.color.r, w.color.g, w.color.b, w.color.a,
        ],
    );
  }

  @override
  void dispose() {
    _handle.layer = null;
    super.dispose();
  }
}
