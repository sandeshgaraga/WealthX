/// Starts an app on a simulated iPhone: with the device's screen and safe areas,
/// the mouse as a finger, and the iOS side of cupertino_native_better drawn by
/// lib/controls.dart.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show FramePhase;

import 'package:cupertino_native_better/sim/bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:money_quest/main.dart' as money_quest;

import 'device.dart';
import 'glass.dart';
import 'guest.dart';
import 'host.dart';
import 'shell.dart';
import 'window.dart';

class _Binding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      SimMessenger(super.createBinaryMessenger());

  @override
  Widget wrapWithDefaultView(Widget rootWidget) =>
      super.wrapWithDefaultView(Shell(child: rootWidget));

  int? _finger;

  @override
  void handlePointerEvent(PointerEvent event) {
    if (event.kind != PointerDeviceKind.mouse) {
      return super.handlePointerEvent(event);
    }
    final inside = Shell.onScreen(event.position);
    switch (event) {
      case PointerDownEvent():
        if (inside && event.buttons != kPrimaryButton) return;
        _finger = event.pointer;
        event = event.copyWith(kind: PointerDeviceKind.touch);
      case PointerMoveEvent() || PointerUpEvent() || PointerCancelEvent():
        if (event.pointer != _finger) return;
        event = event.copyWith(kind: PointerDeviceKind.touch);
      case PointerHoverEvent() when inside:
        // A finger doesn't hover
        event = event.copyWith(position: const Offset(-1, -1));
      case PointerScrollEvent() when inside:
        return _roll(event);
    }
    super.handlePointerEvent(event);
  }

  // A mouse wheel turns in steps. Glides instead of jumping.
  PointerScrollEvent? _wheel;
  Offset _left = Offset.zero;

  void _roll(PointerScrollEvent event) {
    final idle = _wheel == null;
    _wheel = event;
    _left += event.scrollDelta / Shell.scale;
    if (idle) _rollOn();
  }

  void _rollOn() {
    final part = _left.distance < 1 ? _left : _left * .22;
    _left -= part;
    super.handlePointerEvent(_wheel!.by(part));
    if (_left == Offset.zero) {
      _wheel = null;
    } else {
      scheduleFrameCallback((_) => _rollOn());
      scheduleFrame();
    }
  }
}

extension on PointerScrollEvent {
  PointerScrollEvent by(Offset scrollDelta) => PointerScrollEvent(
    viewId: viewId,
    timeStamp: timeStamp,
    kind: kind,
    device: device,
    position: position,
    scrollDelta: scrollDelta,
  );
}

Future<void> main() async {
  // Release builds get this from tool/as_iphone.dart
  if (kDebugMode) debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  _Binding();
  SimUiKitView.builder = NativeHost.new;
  SimHost.handle('cn_alert', (method, args) => Shell.alert(method, args));
  SimHost.handle('cupertino_native', (_, _) async => null);
  guest = const Guest(
    name: 'MoneyQuest',
    icon: 'assets/icon.png',
    package: 'money_quest',
    start: money_quest.main,
  );
  if (Platform.environment['SIM_LOG'] case final path?) _log(path);
  await Future.wait([phone.load(), GlassShaders.load()]);
  await phoneWindow.fit(Phone.around(phone.size));
  await guest.start();
}

/// For tool/try.py: how long each frame took, and where the phone is
void _log(String path) {
  final out = File(path).openWrite();
  SchedulerBinding.instance.addTimingsCallback((frames) {
    for (final f in frames) {
      out.writeln(
        '${f.timestampInMicroseconds(FramePhase.buildStart)} '
        '${f.buildDuration.inMicroseconds} ${f.rasterDuration.inMicroseconds}',
      );
    }
  });
  Shell.moved = (at, scale, ratio) => out.writeln(
    'phone ${at.dx * ratio} ${at.dy * ratio} ${scale * ratio} $ratio',
  );
}
