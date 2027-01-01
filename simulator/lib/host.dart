/// Plays the iOS side: answers method channels and hosts native views
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:cupertino_native_better/sim/bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'controls.dart';
import 'device.dart';
import 'guest.dart';

typedef SimHandler = Future<Object?>? Function(String method, Map args);

abstract final class SimHost {
  static const codec = StandardMethodCodec();
  static final _handlers = <String, SimHandler>{};

  static void handle(String channel, SimHandler? handler) {
    handler == null ? _handlers.remove(channel) : _handlers[channel] = handler;
  }

  /// Calls the app's Dart side, as Swift would
  static void send(String channel, String method, [Object? args]) => ui
      .channelBuffers
      .push(channel, codec.encodeMethodCall(MethodCall(method, args)), (_) {});
}

/// Sends calls meant for iOS to [SimHost] and the rest to Windows
class SimMessenger implements BinaryMessenger {
  SimMessenger(this._real);
  final BinaryMessenger _real;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    final handler = SimHost._handlers[channel];
    if (channel == 'flutter/platform' && message != null) {
      final call = const JSONMethodCodec().decodeMethodCall(message);
      if (call.method == 'SystemChrome.setSystemUIOverlayStyle') {
        // On an iPhone this picks a dark or light clock
        final behind = (call.arguments as Map)['statusBarBrightness'];
        scheduleMicrotask(
          () => phone.setStatus(
            behind == null ? null : behind == 'Brightness.dark',
          ),
        );
      }
    }
    if (handler == null || message == null) return _real.send(channel, message);
    final call = SimHost.codec.decodeMethodCall(message);
    final args = call.arguments;
    return Future(() async {
      final reply = await handler(call.method, args is Map ? args : const {});
      return SimHost.codec.encodeSuccessEnvelope(reply);
    });
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _real.setMessageHandler(channel, handler);

  @override
  // ignore: deprecated_member_use
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
    // ignore: deprecated_member_use
  ) => _real.handlePlatformMessage(channel, data, callback);
}

/// A native view: what the app asked for, and the way back to it
class NativeView {
  NativeView(this.id, this.type, Object? params)
    : params = params is Map ? Map.of(params) : {};
  final int id;
  final String type;
  final Map<Object?, Object?> params;
  ControlState? control;

  String get channel => '${type}_$id';
  void send(String method, [Map<String, Object?>? args]) =>
      SimHost.send(channel, method, args);
}

class NativeHost extends StatefulWidget {
  const NativeHost(this.view, {super.key});
  final SimUiKitView view;

  @override
  State<NativeHost> createState() => _NativeHostState();
}

class _NativeHostState extends State<NativeHost> {
  static int _nextId = 1;
  late final _native = NativeView(
    _nextId++,
    widget.view.viewType,
    widget.view.creationParams,
  );

  @override
  void initState() {
    super.initState();
    SimHost.handle(
      _native.channel,
      (method, args) async => _native.control?.call(method, args),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.view.onPlatformViewCreated?.call(_native.id);
    });
  }

  @override
  void dispose() {
    SimHost.handle(_native.channel, null);
    super.dispose();
  }

  void _send(Phase phase, [Offset at = Offset.zero]) =>
      _native.control?.pointer(phase, at);

  @override
  Widget build(BuildContext context) {
    final control = SizedBox.expand(child: buildControl(_native));
    final wants = {
      for (final Factory f in widget.view.gestureRecognizers ?? const {})
        f.type,
    };
    if (wants.contains(EagerGestureRecognizer)) {
      return RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          EagerGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                EagerGestureRecognizer.new,
                (_) {},
              ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _send(Phase.down, e.localPosition),
          onPointerMove: (e) => _send(Phase.move, e.localPosition),
          onPointerUp: (e) => _send(Phase.up, e.localPosition),
          onPointerCancel: (_) => _send(Phase.cancel),
          child: control,
        ),
      );
    }
    if (wants.isEmpty) return IgnorePointer(child: control);
    final drags = wants.contains(HorizontalDragGestureRecognizer);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onTapDown: (d) => _send(Phase.down, d.localPosition),
      onTapUp: (d) => _send(Phase.up, d.localPosition),
      onTapCancel: () => _send(Phase.cancel),
      onHorizontalDragStart: drags
          ? (d) => _send(Phase.down, d.localPosition)
          : null,
      onHorizontalDragUpdate: drags
          ? (d) => _send(Phase.move, d.localPosition)
          : null,
      onHorizontalDragEnd: drags
          ? (d) => _send(Phase.up, d.localPosition)
          : null,
      onHorizontalDragCancel: drags ? () => _send(Phase.cancel) : null,
      child: control,
    );
  }
}

/// The app's pictures are filed under its package here
class AppAssets extends CachingAssetBundle {
  static String _path(String key) =>
      key.startsWith('assets/') ? 'packages/${guest.package}/$key' : key;

  @override
  Future<ByteData> load(String key) => rootBundle.load(_path(key));

  @override
  Future<ui.ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(_path(key));
}
