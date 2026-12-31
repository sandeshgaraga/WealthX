/// The browser's version of iOS platform views. The Dart half of the package
/// runs unchanged and talks to its method channels as on an iPhone;
/// web/simulator.js plays the Swift half.
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

@JS('SimNative.create')
external void _create(
  int id,
  String type,
  String params,
  JSObject element,
  JSFunction send,
);
@JS('SimNative.call')
external JSPromise<JSString?> _call(int id, String method, String args);
@JS('SimNative.pointer')
external void _pointer(int id, String phase, double x, double y);
@JS('SimNative.dispose')
external void _dispose(int id);
@JS('SimNative.alert')
external JSPromise<JSString?> _alert(String args);

String _encode(Object? value) => jsonEncode(
  value,
  toEncodable: (o) => o is TypedData ? null : o.toString(),
);

/// Channel names are the view type and id, except for these
const _channelNames = {'CNContextMenuPreview': 'CNContextMenuPreview'};

void registerNativeChannels() {
  webPluginRegistrar.registerMessageHandler();
  for (final (name, handler) in <(String, Future<Object?> Function(MethodCall))>[
    (
      'cn_alert',
      (call) async {
        if (call.method != 'show') return null;
        final reply = await _alert(_encode(call.arguments)).toDart;
        return reply == null ? null : jsonDecode(reply.toDart);
      },
    ),
    ('cupertino_native', (_) async => null),
  ]) {
    MethodChannel(
      name,
      const StandardMethodCodec(),
      webPluginRegistrar,
    ).setMethodCallHandler(handler);
  }
}

class SimUiKitView extends StatefulWidget {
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

  final String viewType;
  final PlatformViewCreatedCallback? onPlatformViewCreated;
  final PlatformViewHitTestBehavior hitTestBehavior;
  final TextDirection? layoutDirection;
  final dynamic creationParams;
  final MessageCodec<dynamic>? creationParamsCodec;
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  @override
  State<SimUiKitView> createState() => _SimUiKitViewState();
}

class _SimUiKitViewState extends State<SimUiKitView> {
  static int _nextId = 1;
  late final int _id = _nextId++;
  late final MethodChannel _channel = MethodChannel(
    '${_channelNames[widget.viewType] ?? widget.viewType}_$_id',
    const StandardMethodCodec(),
    webPluginRegistrar,
  );
  bool _created = false;

  void _onElement(Object element) {
    _channel.setMethodCallHandler((call) async {
      final reply = await _call(_id, call.method, _encode(call.arguments))
          .toDart;
      return reply == null ? null : jsonDecode(reply.toDart);
    });
    void send(String method, String args) {
      if (mounted) _channel.invokeMethod<void>(method, jsonDecode(args));
    }

    _create(
      _id,
      widget.viewType,
      _encode(widget.creationParams),
      element as JSObject,
      send.toJS,
    );
    _created = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPlatformViewCreated?.call(_id);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    if (_created) {
      _dispose(_id);
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  void _send(String phase, [Offset at = Offset.zero]) =>
      _pointer(_id, phase, at.dx, at.dy);

  @override
  Widget build(BuildContext context) {
    // The browser's view never sees touches. They take part in Flutter's
    // gesture arena here, with the gestures the package asks for.
    final view = IgnorePointer(
      child: HtmlElementView.fromTagName(
        tagName: 'div',
        onElementCreated: _onElement,
      ),
    );
    final wants = {
      for (final f in widget.gestureRecognizers ?? const {}) f.type,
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
          onPointerDown: (e) => _send('down', e.localPosition),
          onPointerMove: (e) => _send('move', e.localPosition),
          onPointerUp: (e) => _send('up', e.localPosition),
          onPointerCancel: (_) => _send('cancel'),
          child: view,
        ),
      );
    }
    if (wants.isEmpty) return view;
    final drags = wants.contains(HorizontalDragGestureRecognizer);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onTapDown: (d) => _send('down', d.localPosition),
      onTapUp: (d) => _send('up', d.localPosition),
      onTapCancel: () => _send('cancel'),
      onHorizontalDragStart: drags
          ? (d) => _send('down', d.localPosition)
          : null,
      onHorizontalDragUpdate: drags
          ? (d) => _send('move', d.localPosition)
          : null,
      onHorizontalDragEnd: drags ? (d) => _send('up', d.localPosition) : null,
      onHorizontalDragCancel: drags ? () => _send('cancel') : null,
      child: view,
    );
  }
}
