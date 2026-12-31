/// Works around an iOS engine detail that browsers don't have
library;

import 'package:flutter/widgets.dart';

class CNSliceBridge extends StatelessWidget {
  const CNSliceBridge({super.key, required this.child});
  final Widget child;

  static bool isOverlayBridge(Object? _) => false;

  @override
  Widget build(BuildContext context) => child;
}
