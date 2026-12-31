/// Starts MoneyQuest as if on an iPhone: with the device's safe areas, and with
/// the native side of cupertino_native_better answered by web/simulator.js.
library;

import 'dart:js_interop';

import 'package:cupertino_native_better/sim/bridge.dart';
import 'package:flutter/widgets.dart';
import 'package:money_quest/main.dart' as app;

@JS('SimDevice.insets')
external JSArray<JSNumber> _insets();

@JS('SimDevice.onChange')
external set _onChange(JSFunction f);

class _Binding extends WidgetsFlutterBinding {
  @override
  Widget wrapWithDefaultView(Widget rootWidget) =>
      super.wrapWithDefaultView(_Device(child: rootWidget));
}

class _Device extends StatefulWidget {
  const _Device({required this.child});
  final Widget child;

  @override
  State<_Device> createState() => _DeviceState();
}

class _DeviceState extends State<_Device> {
  @override
  void initState() {
    super.initState();
    _onChange = (() => setState(() {})).toJS;
  }

  @override
  Widget build(BuildContext context) {
    final [top, right, bottom, left] = [
      for (final n in _insets().toDart) n.toDartDouble,
    ];
    final safe = EdgeInsets.fromLTRB(left, top, right, bottom);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(padding: safe, viewPadding: safe),
      child: widget.child,
    );
  }
}

Future<void> main() async {
  _Binding();
  registerNativeChannels();
  await app.main();
}
