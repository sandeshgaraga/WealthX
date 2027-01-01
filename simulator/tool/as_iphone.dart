// Flutter fixes the platform when it builds a release. Makes the copy of
// Flutter in the given folder build as if for an iPhone. Only for a throwaway
// copy, as on GitHub: every app built with that copy is affected.
// dart tool/as_iphone.dart <flutter folder>
import 'dart:io';

void main(List<String> args) {
  final file = File(
    '${args.single}/packages/flutter/lib/src/foundation/_platform_io.dart',
  );
  const real = '  platform.TargetPlatform? result;\n  if (Platform.isAndroid)';
  const iphone =
      '  if (!kDebugMode) return platform.TargetPlatform.iOS;\n$real';
  final code = file.readAsStringSync().replaceAll('\r\n', '\n');
  if (code.contains(iphone)) return;
  if (!code.contains(real)) throw 'Flutter changed: update tool/as_iphone.dart';
  file.writeAsStringSync(code.replaceFirst(real, iphone));
}
