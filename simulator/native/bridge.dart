/// The simulator's version of iOS platform views. The Dart half of the package
/// runs unchanged and talks to its method channels as on an iPhone. The app
/// that hosts it (simulator/lib) plays the Swift half.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class SimUiKitView extends StatelessWidget {
  const SimUiKitView({
    super.key,
    required this.viewType,
    this.onPlatformViewCreated,
    this.hitTestBehavior = PlatformViewHitTestBehavior.opaque,
    this.layoutDirection,
    this.creationParams,
    this.creationParamsCodec,
    this.gestureRecognizers,
  });

  /// Set by the simulator before the app starts
  static late Widget Function(SimUiKitView view) builder;

  final String viewType;
  final PlatformViewCreatedCallback? onPlatformViewCreated;
  final PlatformViewHitTestBehavior hitTestBehavior;
  final TextDirection? layoutDirection;
  final dynamic creationParams;
  final MessageCodec<dynamic>? creationParamsCodec;
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  @override
  Widget build(BuildContext context) => builder(this);
}

/// Cuts off a tab bar's shadow where iOS does, 14 points above it
class SimBarClip extends StatelessWidget {
  const SimBarClip({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ClipRect(clipper: const _BarClip(), child: child);
}

class _BarClip extends CustomClipper<Rect> {
  const _BarClip();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -14, size.width, size.height);

  @override
  bool shouldReclip(_BarClip oldClipper) => false;
}
