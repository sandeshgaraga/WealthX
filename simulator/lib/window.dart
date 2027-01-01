/// The window on the PC. It takes the shape of the phone in it, and keeps that
/// shape when it is resized: see windows/runner/flutter_window.cpp.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'device.dart';

final phoneWindow = PhoneWindow._();

class PhoneWindow with WidgetsBindingObserver {
  PhoneWindow._() {
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'zoomed') phone.zoomed(call.arguments as double);
    });
  }

  static const _channel = MethodChannel('simulator/window');

  /// The room around the phone. The toolbar is at the top.
  static const around = EdgeInsets.fromLTRB(16, 66, 16, 16);

  /// Leaves the toolbar its full width
  static const narrowest = 336.0;

  VoidCallback? _change;

  /// Gives the window the right size for a phone
  Future<void> fit(Size body) async {
    try {
      await _channel.invokeMethod<void>('fit', [
        body.width, body.height, //
        around.horizontal, around.vertical, narrowest, phone.zoom,
      ]);
    } on MissingPluginException {
      // The phone fits itself into the window it gets
    }
  }

  /// Makes a [change] that gives the phone another [body]. The window gets its
  /// new size in the same frame.
  Future<void> change(Size body, VoidCallback change) async {
    didChangeMetrics();
    _change = change;
    await fit(body);
    didChangeMetrics();
  }

  @override
  void didChangeMetrics() {
    final change = _change;
    _change = null;
    change?.call();
  }

  /// Where the phone's screen goes in a window of [size], and how large. On
  /// whole pixels, [ratio] to a point, so that its edges are sharp.
  static (Offset, double) place(Size size, Size screen, double ratio) {
    final body = Phone.around(screen), room = around.deflateSize(size);
    var scale = math.min(room.width / body.width, room.height / body.height);
    final across = (math.max(scale, .05) * screen.width * ratio).floor();
    scale = across / ratio / screen.width;
    double whole(double v) => (v * ratio).roundToDouble() / ratio;
    return (
      Offset(
        whole((size.width - screen.width * scale) / 2),
        whole(around.top + (room.height - screen.height * scale) / 2),
      ),
      scale,
    );
  }
}
