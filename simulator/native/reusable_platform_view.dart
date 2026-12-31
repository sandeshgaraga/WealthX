import 'package:cupertino_native_better/sim/bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class ReusableDarwinPlatformView extends StatelessWidget {
  const ReusableDarwinPlatformView({
    super.key,
    required this.viewType,
    this.creationParams,
    this.creationParamsCodec = const StandardMessageCodec(),
    this.onPlatformViewCreated,
    this.onPlatformViewReused,
    this.gestureRecognizers,
    this.hitTestBehavior = PlatformViewHitTestBehavior.opaque,
    this.reuseKey,
    this.reuse = true,
    this.memo,
  });

  final String viewType;
  final dynamic creationParams;
  final MessageCodec<dynamic> creationParamsCodec;
  final PlatformViewCreatedCallback? onPlatformViewCreated;
  final void Function(int id, Object? memo)? onPlatformViewReused;
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;
  final PlatformViewHitTestBehavior hitTestBehavior;
  final String? reuseKey;
  final bool reuse;
  final Object? Function(int id)? memo;

  @override
  Widget build(BuildContext context) => SimUiKitView(
    viewType: viewType,
    creationParams: creationParams,
    creationParamsCodec: creationParamsCodec,
    onPlatformViewCreated: onPlatformViewCreated,
    gestureRecognizers: gestureRecognizers,
    hitTestBehavior: hitTestBehavior,
  );
}
