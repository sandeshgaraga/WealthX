// Copies the version of cupertino_native_better the app uses into
// .native/ and swaps its iOS platform views for ones the simulator draws.
// Run from this folder, after `flutter pub get` in the app.
import 'dart:convert';
import 'dart:io';

void main() {
  final config = File('../.dart_tool/package_config.json');
  if (!config.existsSync()) {
    stderr.writeln('Run "flutter pub get" in the app folder first.');
    exit(1);
  }
  final packages = (jsonDecode(config.readAsStringSync()) as Map)['packages'];
  final entry = (packages as List).firstWhere(
    (p) => p['name'] == 'cupertino_native_better',
  );
  final root = entry['rootUri'] as String;
  final from = Directory.fromUri(
    config.absolute.uri.resolve(root.endsWith('/') ? root : '$root/'),
  );
  final to = Directory('.native/cupertino_native_better');
  if (to.existsSync()) to.deleteSync(recursive: true);
  to.createSync(recursive: true);

  // Without the plugin section, so no iOS code is looked for
  final spec = File.fromUri(
    from.uri.resolve('pubspec.yaml'),
  ).readAsStringSync().replaceAll('\r\n', '\n');
  File(
    '${to.path}/pubspec.yaml',
  ).writeAsStringSync(spec.split(RegExp(r'^flutter:$', multiLine: true)).first);
  final license = File.fromUri(from.uri.resolve('LICENSE'));
  if (license.existsSync()) license.copySync('${to.path}/LICENSE');

  final lib = Directory.fromUri(from.uri.resolve('lib/'));
  for (final file in lib.listSync(recursive: true).whereType<File>()) {
    final path = file.uri.path.substring(lib.uri.path.length);
    final out = File('${to.path}/lib/$path')..createSync(recursive: true);
    if (path == 'utils/slice_bridge.dart' ||
        path == 'utils/reusable_platform_view.dart') {
      continue; // replaced below
    }
    var code = file.readAsStringSync();
    var patched = code
        .replaceAll(
          RegExp("import 'dart:io'[^;]*;"),
          "import 'package:cupertino_native_better/sim/platform.dart';",
        )
        .replaceAll(RegExp(r'\bkIsWeb\b'), 'false');
    // On an iPhone the bar's shadow reaches a little past its view
    if (path.endsWith('components/tab_bar.dart')) {
      patched = patched.replaceAll('child: ClipRect(', 'child: SimBarClip(');
    }
    final views = RegExp(r'(?<![A-Za-z`])UiKitView\(');
    if (views.hasMatch(patched)) {
      patched = patched.replaceAll(views, 'SimUiKitView(');
      patched = patched.replaceFirst(
        RegExp('^import ', multiLine: true),
        "import 'package:cupertino_native_better/sim/bridge.dart';\nimport ",
      );
    }
    out.writeAsStringSync(patched);
  }
  for (final file in Directory('native').listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    final folder = name == 'bridge.dart' || name == 'platform.dart'
        ? 'sim'
        : 'utils';
    Directory('${to.path}/lib/$folder').createSync(recursive: true);
    file.copySync('${to.path}/lib/$folder/$name');
  }
  stdout.writeln('Native views ready (${from.path}).');
}
