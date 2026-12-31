// Packs build/web into one HTML file that opens with a double-click.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final web = Directory('build/web');
  String text(String name) => File('${web.path}/$name').readAsStringSync();
  final files = <String, String>{};
  void add(File file) {
    final name = file.path.replaceAll(r'\', '/').substring('build/web/'.length);
    files[name] = base64Encode(GZipCodec(level: 9).encode(file.readAsBytesSync()));
  }

  for (final name in [
    'main.dart.js',
    'canvaskit/chromium/canvaskit.js',
    'canvaskit/chromium/canvaskit.wasm',
    'icon.png',
  ]) {
    add(File('${web.path}/$name'));
  }
  for (final file
      in Directory('${web.path}/assets').listSync(recursive: true)) {
    if (file is File && !file.path.endsWith('NOTICES')) add(file);
  }

  // Everything Flutter loads by address comes out of FILES instead
  var boot = text('flutter_bootstrap.js').replaceAll(
    '//# sourceMappingURL=flutter.js.map',
    '',
  );
  final start = boot.lastIndexOf('_flutter.loader.load(');
  final load = boot.substring(start);
  boot = boot
      .substring(0, start)
      .replaceAllMapped(
        RegExp(r'import\((d|l|u)\)'),
        (m) => 'import(__url(${m[1]}))',
      )
      .replaceAllMapped(
        RegExp(r'(\w)\.src=([^,;]+)([,;])'),
        (m) => '${m[1]}.src=__url(${m[2]})${m[3]}',
      );

  String inline(String js) => js.replaceAll('</script', r'<\/script');
  final icon = base64Encode(File('${web.path}/favicon.png').readAsBytesSync());
  final big = base64Encode(File('${web.path}/icon.png').readAsBytesSync());
  final shim = '''
const FILES=${jsonEncode(files)};
const TYPES={js:'text/javascript',wasm:'application/wasm',png:'image/png',json:'application/json'};
const blobs={},urls={},names=Object.keys(FILES);
const nameOf=(u)=>{u=decodeURI(String(u&&u.url||u));return names.find((n)=>u===n||u.endsWith('/'+n))};
window.__url=(u)=>urls[nameOf(u)]||u;
window.SimIcon='data:image/png;base64,$big';
window.SimConfig={canvasKitBaseUrl:'canvaskit/'};
const unpacked=Promise.all(names.map(async(n)=>{
  const raw=Uint8Array.from(atob(FILES[n]),(c)=>c.charCodeAt(0));
  const buf=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  blobs[n]=new Blob([buf],{type:TYPES[n.split('.').pop()]||'application/octet-stream'});
  if(n.endsWith('.js'))urls[n]=URL.createObjectURL(blobs[n]);
}));
{const real=window.fetch.bind(window);window.fetch=async(u,o)=>{const n=nameOf(u);if(!n)return real(u,o);await unpacked;return new Response(blobs[n],{headers:{'Content-Type':blobs[n].type}})}}
''';
  final page = text('index.html')
      .replaceFirst(RegExp(r'\s*<base [^>]*>'), '')
      .replaceFirst('href="favicon.png"', 'href="data:image/png;base64,$icon"')
      .replaceFirst(
        '<link rel="stylesheet" href="simulator.css">',
        '<style>${text('simulator.css')}</style>',
      )
      .replaceFirst(
        '<script src="symbols.js"></script>',
        '<script>${inline(shim)}</script><script>${inline(text('symbols.js'))}</script>',
      )
      .replaceFirst(
        '<script src="simulator.js"></script>',
        '<script>${inline(text('simulator.js'))}</script>',
      )
      .replaceFirst(
        '<script src="flutter_bootstrap.js" async></script>',
        '<script>${inline(boot)}\nunpacked.then(()=>{${inline(load)}});</script>',
      );
  final out = args.isEmpty ? 'build/iPhone Simulator.html' : args.first;
  File(out).writeAsStringSync(page);
  stdout.writeln('$out (${(page.length / 1e6).toStringAsFixed(1)} MB)');
}
