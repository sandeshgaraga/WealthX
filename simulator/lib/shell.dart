/// The window: a toolbar, the phone, and iOS around the app
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as dart_ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart' show DefaultMaterialLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'controls.dart';
import 'device.dart';
import 'glass.dart';
import 'host.dart';

const _white = Color(0xFFFFFFFF), _black = Color(0xFF000000);

class Shell extends StatefulWidget {
  const Shell({super.key, required this.child});
  final Widget child;

  static final _screen = GlobalKey();
  static final _body = GlobalKey<_BodyState>();
  static double scale = 1;

  static bool onScreen(Offset at) {
    final box = _screen.currentContext?.findRenderObject();
    return box is RenderBox &&
        box.hasSize &&
        (Offset.zero & box.size).contains(box.globalToLocal(at));
  }

  static Future<Object?> alert(String method, Map args) async =>
      method == 'show' ? _body.currentState?._alert(args) : null;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final _entry = OverlayEntry(
    builder: (_) => _Body(key: Shell._body, app: widget.child),
  );

  @override
  void didUpdateWidget(Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _entry.markNeedsBuild(),
    );
  }

  @override
  Widget build(BuildContext context) => Localizations(
    locale: const Locale('en', 'US'),
    delegates: const [
      DefaultWidgetsLocalizations.delegate,
      DefaultMaterialLocalizations.delegate,
      DefaultCupertinoLocalizations.delegate,
    ],
    child: DefaultTextEditingShortcuts(
      child: TapRegionSurface(
        child: FocusScope(
          autofocus: true,
          child: Overlay(initialEntries: [_entry]),
        ),
      ),
    ),
  );
}

class _Body extends StatefulWidget {
  const _Body({super.key, required this.app});
  final Widget app;

  @override
  State<_Body> createState() => _BodyState();
}

enum _Page { app, settings }

class _BodyState extends State<_Body> with TickerProviderStateMixin {
  final _assets = AppAssets();
  final _icons = {for (final p in _Page.values) p: GlobalKey()};
  late final _motion = {
    for (final p in _Page.values) p: AnimationController(vsync: this),
  };
  _Page? _open;
  double? _drag;
  double _dragFrom = 0;
  bool _asleep = false, _choosing = false;
  int _run = 0;
  String? _note;
  Timer? _noteOff;
  final _alerts = <_AlertRequest>[];
  final _window = GlobalKey();

  @override
  void initState() {
    super.initState();
    phone.addListener(_changed);
    FocusManager.instance.addEarlyKeyEventHandler(_key);
    Timer(const Duration(milliseconds: 350), () => _show(_Page.app));
  }

  @override
  void dispose() {
    phone.removeListener(_changed);
    FocusManager.instance.removeEarlyKeyEventHandler(_key);
    _noteOff?.cancel();
    for (final m in _motion.values) {
      m.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() {});

  /// The PC keyboard: the window's own shortcuts, then the editing keys, which
  /// Flutter leaves to iOS when it runs on an iPhone
  KeyEventResult _key(KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final ctrl = keys.isControlPressed, shift = keys.isShiftPressed;
    final key = event.logicalKey;
    final field = FocusManager.instance.primaryFocus?.context;
    if (field != null &&
        field.findAncestorWidgetOfExactType<EditableText>() != null) {
      final back = key == LogicalKeyboardKey.backspace;
      final left = key == LogicalKeyboardKey.arrowLeft;
      final home = key == LogicalKeyboardKey.home;
      const all = SelectionChangedCause.keyboard;
      final intent = switch (key) {
        LogicalKeyboardKey.backspace || LogicalKeyboardKey.delete =>
          ctrl
              ? DeleteToNextWordBoundaryIntent(forward: !back)
              : DeleteCharacterIntent(forward: !back),
        LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowRight =>
          ctrl
              ? ExtendSelectionToNextWordBoundaryIntent(
                  forward: !left,
                  collapseSelection: !shift,
                )
              : null,
        LogicalKeyboardKey.home ||
        LogicalKeyboardKey.end => ExtendSelectionToLineBreakIntent(
          forward: !home,
          collapseSelection: !shift,
        ),
        LogicalKeyboardKey.keyA when ctrl && !shift =>
          const SelectAllTextIntent(all),
        LogicalKeyboardKey.keyC when ctrl => CopySelectionTextIntent.copy,
        LogicalKeyboardKey.keyX when ctrl => const CopySelectionTextIntent.cut(
          all,
        ),
        LogicalKeyboardKey.keyV when ctrl => const PasteTextIntent(all),
        LogicalKeyboardKey.keyZ when ctrl =>
          shift ? const RedoTextIntent(all) : const UndoTextIntent(all),
        _ => null,
      };
      if (intent != null) {
        Actions.maybeInvoke(field, intent);
        return KeyEventResult.handled;
      }
    }
    if (!ctrl || event is! KeyDownEvent) return KeyEventResult.ignored;
    final action = switch (key) {
      LogicalKeyboardKey.keyH when shift => _home,
      LogicalKeyboardKey.keyA when shift => _flipDark,
      LogicalKeyboardKey.keyS => () => _shoot(shift),
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowRight => _rotate,
      _ => null,
    };
    action?.call();
    return action == null ? KeyEventResult.ignored : KeyEventResult.handled;
  }

  void _show(_Page page) {
    if (!mounted || _open == page) return;
    setState(() => _open = page);
    _motion[page]!.animateTo(
      1,
      duration: const Duration(milliseconds: 460),
      curve: const Cubic(.22, 1, .3, 1),
    );
  }

  void _home() {
    final page = _open;
    setState(() {
      _asleep = false;
      _open = null;
    });
    if (page == null) return;
    _motion[page]!
        .animateBack(
          0,
          duration: const Duration(milliseconds: 420),
          curve: const Cubic(.3, .9, .3, 1),
        )
        .whenComplete(() => mounted ? setState(() => _drag = null) : null);
  }

  void _flipDark() => phone.set(dark: !phone.dark);
  void _rotate() => phone.set(wide: !phone.wide);

  void _say(String text) {
    _noteOff?.cancel();
    setState(() => _note = text);
    _noteOff = Timer(
      const Duration(seconds: 4),
      () => mounted ? setState(() => _note = null) : null,
    );
  }

  /// A picture of the iPhone's screen, or of the whole window
  Future<void> _shoot([bool window = false]) async {
    try {
      final boundary =
          (window ? _window : Shell._screen).currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      const ratio = 3.0;
      final dart_ui.Image image;
      try {
        // ignore: invalid_use_of_protected_member
        BehindLayer.capture = (boundary.layer!, ratio);
        image = boundary.toImageSync(pixelRatio: ratio);
      } finally {
        BehindLayer.capture = null;
      }
      final png = await image.toByteData(format: dart_ui.ImageByteFormat.png);
      image.dispose();
      final folder =
          await getDownloadsDirectory() ?? await getTemporaryDirectory();
      final time = DateTime.now().toString().split('.').first;
      final name =
          'Simulator ${window ? 'Window' : 'Screenshot'} - '
          '${phone.model.label} - '
          '${time.replaceAll(':', '.')}.png';
      await File(
        '${folder.path}${Platform.pathSeparator}$name',
      ).writeAsBytes(png!.buffer.asUint8List());
      _say('Screenshot saved to ${folder.path.split(RegExp(r'[/\\]')).last}');
    } catch (error) {
      _say('The screenshot could not be saved: $error');
    }
  }

  Future<void> _erase() async {
    final answer = await _alert({
      'title': 'Erase MoneyQuest data?',
      'message': 'Coins, goals and progress start over.',
      'actions': [
        {'label': 'Cancel', 'style': 'cancel'},
        {'label': 'Erase', 'style': 'destructive'},
      ],
    });
    if (answer['index'] != 1) return;
    await phone.eraseApp();
    setState(() => _run++);
    await app();
    _say('MoneyQuest starts fresh');
  }

  /// Starts the app again
  static late Future<void> Function() app;

  Future<Map<String, Object?>> _alert(Map args) {
    final request = _AlertRequest(args);
    setState(() => _alerts.add(request));
    return request.done.future;
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _window, child: _buildWindow(context));

  Widget _buildWindow(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment.topCenter,
        radius: 1.3,
        colors: [Color(0xFF5F86AD), Color(0xFF2C4A6E), Color(0xFF16283F)],
        stops: [0, .55, 1],
      ),
    ),
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          child: Column(
            spacing: 10,
            children: [
              _Toolbar(this),
              Expanded(child: LayoutBuilder(builder: _stage)),
            ],
          ),
        ),
        if (_choosing) ..._models(),
        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _note == null ? 0 : 1,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xEE1D1D1F),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    _note ?? '',
                    style: ui(13, FontWeight.w500, _white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  List<Widget> _models() => [
    Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _choosing = false),
      ),
    ),
    Positioned(
      top: 62,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in Model.values)
                _Hover(
                  onTap: () {
                    _choosing = false;
                    phone.set(model: m);
                  },
                  radius: 12,
                  child: SizedBox(
                    height: 38,
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            m.label,
                            style: ui(
                              14,
                              FontWeight.w500,
                              const Color(0xFF1D1D1F),
                            ),
                          ),
                        ),
                        if (m == phone.model)
                          const Symbol(
                            'checkmark.alt',
                            size: 17,
                            color: systemBlue,
                          ),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  ];

  Widget _stage(BuildContext context, BoxConstraints room) {
    const bezel = 17.0;
    final size = phone.size;
    final frame = Size(size.width + bezel * 2, size.height + bezel * 2);
    final scale = Shell.scale = math.min(
      1,
      math.min(
        room.maxWidth / (frame.width + 6),
        room.maxHeight / frame.height,
      ),
    );
    return Center(
      child: SizedBox(
        width: frame.width * scale,
        height: frame.height * scale,
        child: OverflowBox(
          minWidth: frame.width,
          maxWidth: frame.width,
          minHeight: frame.height,
          maxHeight: frame.height,
          child: Transform.scale(
            scale: scale,
            child: CustomPaint(
              painter: _Frame(phone.model, phone.wide),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (phone.model != Model.pad && !phone.wide)
                    Positioned(
                      right: -6,
                      top: 232,
                      width: 14,
                      height: 98,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _asleep = !_asleep),
                      ),
                    ),
                  Positioned(
                    left: bezel,
                    top: bezel,
                    width: size.width,
                    height: size.height,
                    child: _lastingClip(
                      radius: BorderRadius.circular(phone.model.corner),
                      child: RepaintBoundary(
                        key: Shell._screen,
                        child: _screen(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _inkWhite => _open == null || (phone.statusDark ?? phone.dark);

  Widget _screen(BuildContext context) {
    final safe = phone.safe;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: phone.size,
        padding: safe,
        viewPadding: safe,
        viewInsets: EdgeInsets.zero,
        platformBrightness: phone.dark ? Brightness.dark : Brightness.light,
        textScaler: TextScaler.noScaling,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ListenableBuilder(
              listenable: Listenable.merge(_motion.values),
              // Not drawn while a page covers all of it
              builder: (context, child) => Offstage(
                offstage:
                    _drag == null && _motion.values.any((m) => m.value == 1),
                child: child,
              ),
              child: _HomeScreen(this),
            ),
          ),
          _page(_Page.settings, _Settings(this)),
          _page(
            _Page.app,
            DefaultAssetBundle(
              bundle: _assets,
              child: KeyedSubtree(key: ValueKey(_run), child: widget.app),
            ),
          ),
          for (final a in _alerts)
            Positioned.fill(
              child: _Alert(
                a,
                key: ObjectKey(a),
                onGone: () => setState(() => _alerts.remove(a)),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(child: _StatusBar(white: _inkWhite)),
          ),
          if (_open != null) _homeBar(),
          if (_asleep)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _asleep = false),
                child: const ColoredBox(color: _black),
              ),
            ),
        ],
      ),
    );
  }

  Widget _homeBar() => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    height: 22,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragStart: (d) => setState(() {
        _dragFrom = d.globalPosition.dy;
        _drag = 0;
      }),
      onVerticalDragUpdate: (d) => setState(
        () =>
            _drag = math.max(0, _dragFrom - d.globalPosition.dy) / Shell.scale,
      ),
      onVerticalDragEnd: (d) {
        if ((_drag ?? 0) > 60 || d.velocity.pixelsPerSecond.dy < -500) {
          _home();
        } else {
          setState(() => _drag = null);
        }
      },
      onVerticalDragCancel: () => setState(() => _drag = null),
      child: Align(
        alignment: const Alignment(0, .24),
        child: Container(
          width: phone.size.width * .358,
          height: 5,
          decoration: BoxDecoration(
            color: _inkWhite ? _white : _black,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    ),
  );

  Rect _iconRect(_Page page) {
    final icon = _icons[page]!.currentContext?.findRenderObject();
    final screen = Shell._screen.currentContext?.findRenderObject();
    if (icon is! RenderBox || screen is! RenderBox || !icon.hasSize) {
      return Rect.fromCenter(
        center: phone.size.center(Offset.zero),
        width: 66,
        height: 66,
      );
    }
    return MatrixUtils.transformRect(
      icon.getTransformTo(screen),
      Offset.zero & icon.size,
    );
  }

  /// A page that grows out of its icon and shrinks back into it
  Widget _page(_Page page, Widget child) => AnimatedBuilder(
    animation: _motion[page]!,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final t = _motion[page]!.value, size = phone.size;
      final hidden = t == 0;
      final d = _drag ?? 0, k = 1 - math.min(.5, d / 900);
      // Where the finger has the page, or the whole screen
      final held = Rect.fromLTWH(
        size.width * (1 - k) / 2,
        size.height * (1 - k) - d * .55,
        size.width * k,
        size.height * k,
      );
      final now = hidden ? held : Rect.lerp(_iconRect(page), held, t)!;
      final zoom = now.width / size.width;
      final whole = t == 1 && d == 0;
      return Positioned.fill(
        child: Offstage(
          offstage: hidden,
          child: TickerMode(
            enabled: !hidden,
            child: IgnorePointer(
              ignoring: _open != page || d > 0,
              child: Transform(
                transform: Matrix4.translationValues(now.left, now.top, 0)
                  ..scaleByDouble(zoom, zoom, 1, 1),
                child: _lastingClip(
                  behavior: whole ? Clip.none : Clip.antiAlias,
                  clipper: whole
                      ? null
                      : _Cut(
                          now.height / zoom,
                          dart_ui.lerpDouble(17 / zoom, phone.model.corner, t)!,
                        ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      child!,
                      if (t < .4 && !hidden)
                        Align(
                          alignment: Alignment.topCenter,
                          child: Opacity(
                            opacity: 1 - t / .4,
                            child: _IconArt(page, size: size.width),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Called by main: how to start the app again after its data is erased
void restartWith(Future<void> Function() app) => _BodyState.app = app;

class _Cut extends CustomClipper<RRect> {
  const _Cut(this.height, this.radius);
  final double height, radius;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, size.width, math.min(size.height, height)),
    Radius.circular(radius),
  );

  @override
  bool shouldReclip(_Cut old) => old.height != height || old.radius != radius;
}

/// The phone's body
class _Frame extends CustomPainter {
  const _Frame(this.model, this.wide);
  final Model model;
  final bool wide;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(model.corner + 17),
    );
    canvas.drawRRect(
      body.shift(const Offset(0, 26)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32),
    );
    if (model != Model.pad && !wide) {
      final key = Paint()..color = const Color(0xFF9DA3AA);
      for (final (x, y, h) in [
        (-3.0, 150.0, 32.0),
        (-3.0, 206.0, 60.0),
        (-3.0, 280.0, 60.0),
        (size.width - 2, 232.0, 98.0),
      ]) {
        canvas.drawRRect(
          RRect.fromLTRBR(x, y, x + 5, y + h, const Radius.circular(2)),
          key,
        );
      }
    }
    for (final (inset, color) in const [
      (0.0, Color(0xFF6B7178)),
      (1.0, Color(0xFFC9CED4)),
      (4.5, Color(0xFF7D838A)),
      (5.5, _black),
    ]) {
      canvas.drawRRect(body.deflate(inset), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_Frame old) => old.model != model || old.wide != wide;
}

/// A rounded clip that lasts. When a clip inside it changes nothing, as a
/// full-screen list's does, Flutter's renderer forgets this one instead, and
/// the corners turn square after the next piece of glass (see
/// EntityPassClipStack::RecordRestore). So there are spare ones to forget.
Widget _lastingClip({
  required Widget child,
  CustomClipper<RRect>? clipper,
  BorderRadius radius = BorderRadius.zero,
  Clip behavior = Clip.antiAlias,
}) {
  for (var i = 0; i < 8; i++) {
    child = ClipRRect(
      borderRadius: radius,
      clipper: clipper,
      clipBehavior: behavior,
      child: child,
    );
  }
  return child;
}

class _Hover extends StatefulWidget {
  const _Hover({
    required this.onTap,
    required this.child,
    this.radius = 99,
    this.label,
  });
  final VoidCallback onTap;
  final Widget child;
  final double radius;
  final String? label;

  @override
  State<_Hover> createState() => _HoverState();
}

class _HoverState extends State<_Hover> {
  bool _over = false, _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.fromRGBO(
              0,
              0,
              0,
              _down
                  ? .14
                  : _over
                  ? .07
                  : 0,
            ),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
          child: widget.child,
        ),
      ),
    ),
  );
}

class _Toolbar extends StatelessWidget {
  const _Toolbar(this.body);
  final _BodyState body;

  Widget _button(String symbol, String label, VoidCallback act) => _Hover(
    label: label,
    onTap: act,
    child: SizedBox.square(
      dimension: 34,
      child: Center(
        child: Symbol(symbol, size: 19, color: const Color(0xFF3A3C40)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    height: 46,
    padding: const EdgeInsets.fromLTRB(6, 5, 8, 5),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F5F7),
      borderRadius: BorderRadius.circular(99),
      boxShadow: const [
        BoxShadow(
          color: Color(0x44000000),
          blurRadius: 24,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        _Hover(
          label: 'Choose a device',
          onTap: () => body._choose(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              spacing: 8,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      phone.model.label,
                      style: ui(13, FontWeight.w600, const Color(0xFF1D1D1F)),
                    ),
                    Text(
                      'iOS $iosVersion',
                      style: ui(11, FontWeight.w400, const Color(0xFF5D6066)),
                    ),
                  ],
                ),
                const Symbol(
                  'chevron.down',
                  size: 12,
                  color: Color(0xFF5D6066),
                ),
              ],
            ),
          ),
        ),
        _button('house', 'Home', body._home),
        _button('camera', 'Save a screenshot', body._shoot),
        _button('rotate.left', 'Rotate', body._rotate),
        _button('circle.lefthalf.fill', 'Light or dark', body._flipDark),
      ],
    ),
  );
}

extension on _BodyState {
  // ignore: invalid_use_of_protected_member
  void _choose() => setState(() => _choosing = !_choosing);
}

class _IconArt extends StatelessWidget {
  const _IconArt(this.page, {required this.size});
  final _Page page;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 17 / 66),
      child: page == _Page.app
          ? Image.asset(
              'assets/icon.png',
              bundle: rootBundle,
              fit: BoxFit.cover,
            )
          : DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFB9BEC6), Color(0xFF7E858F)],
                ),
              ),
              child: Center(
                child: Symbol(
                  'gear.alt.fill',
                  size: size * 40 / 66,
                  color: _white,
                ),
              ),
            ),
    ),
  );
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen(this.body);
  final _BodyState body;

  Widget _icon(_Page page, [String? label]) => GestureDetector(
    onTap: () => body._show(page),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        KeyedSubtree(key: body._icons[page], child: _IconArt(page, size: 66)),
        if (label != null)
          Text(
            label,
            style: ui(12, FontWeight.w500, _white).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0x66000000),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pad = phone.model == Model.pad;
    return CustomPaint(
      painter: _Wallpaper(phone.dark),
      child: Stack(
        children: [
          Positioned(
            left: phone.safe.left + 26,
            top: phone.safe.top + 16,
            child: _icon(_Page.app, 'MoneyQuest'),
          ),
          Positioned(
            left: pad ? phone.size.width / 2 - 110 : 12,
            right: pad ? phone.size.width / 2 - 110 : 12,
            bottom: 12,
            height: 98,
            child: GlassPane(
              look: const GlassLook(
                clear: true,
                radius: 36,
                blur: 5,
                edge: 26,
                power: 36,
              ),
              child: Center(child: _icon(_Page.settings)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Wallpaper extends CustomPainter {
  const _Wallpaper(this.dark);
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-.3, -1),
          end: const Alignment(.3, 1),
          colors: dark
              ? const [Color(0xFF0C1B3C), Color(0xFF0A2658), Color(0xFF040A1C)]
              : const [
                  Color(0xFFA9D8FF),
                  Color(0xFF5AA4F2),
                  Color(0xFF2352B8),
                  Color(0xFF0D2260),
                ],
          stops: dark ? const [0, .5, 1] : const [0, .38, .7, 1],
        ).createShader(all),
    );
    for (final (x, y, w, h, light, night) in const [
      (.82, .12, .7, .34, Color(0xFFFFD9A8), Color(0xFF42518A)),
      (.10, .30, .9, .40, Color(0xFF7FC4FF), Color(0xFF12407A)),
      (.90, .62, 1.1, .45, Color(0xFF2F6FE0), Color(0xFF0F3A8C)),
    ]) {
      final color = dark ? night : light;
      canvas
        ..save()
        ..translate(size.width * x, size.height * y)
        ..scale(size.width * w, size.height * h)
        ..drawCircle(
          Offset.zero,
          1,
          Paint()
            ..shader = RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Wallpaper old) => old.dark != dark;
}

class _StatusBar extends StatefulWidget {
  const _StatusBar({required this.white});
  final bool white;

  @override
  State<_StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends State<_StatusBar> {
  late final _tick = Timer.periodic(
    const Duration(seconds: 5),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.white ? _white : _black;
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final time = '$hour:${now.minute.toString().padLeft(2, '0')}';
    final signal = CustomPaint(
      size: const Size(85, 14.33),
      painter: _Signal(color),
    );
    if (phone.model == Model.pad) {
      return Stack(
        children: [
          Positioned(
            left: 22,
            top: 5,
            child: Text(time, style: ui(13, FontWeight.w600, color)),
          ),
          Positioned(
            right: 18,
            top: 5,
            child: Transform.scale(
              scale: .84,
              alignment: Alignment.centerRight,
              child: signal,
            ),
          ),
        ],
      );
    }
    final island = DecoratedBox(
      decoration: BoxDecoration(
        color: _black,
        borderRadius: BorderRadius.circular(20),
      ),
    );
    if (phone.wide) {
      return Stack(
        children: [
          Positioned(
            left: 14,
            top: phone.size.height / 2 - 62.5,
            width: 37,
            height: 125,
            child: island,
          ),
        ],
      );
    }
    final side = phone.size.width / 2 - 62.5;
    return Stack(
      children: [
        Positioned(left: side, top: 14, width: 125, height: 37, child: island),
        Positioned(
          left: 12,
          width: side - 12,
          top: 14,
          height: 38,
          child: Center(
            child: Text(time, style: ui(17, FontWeight.w600, color)),
          ),
        ),
        Positioned(
          right: 10,
          width: side - 10,
          top: 14,
          height: 38,
          child: Center(child: signal),
        ),
      ],
    );
  }
}

/// Signal bars, Wi-Fi and battery, sized as in the Figma kit
class _Signal extends CustomPainter {
  const _Signal(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    for (final (i, h) in const [6.33, 8.67, 11.0, 13.67].indexed) {
      canvas.drawRRect(
        RRect.fromLTRBR(
          i * 5.67,
          14 - h,
          i * 5.67 + 3.33,
          14,
          const Radius.circular(1.1),
        ),
        fill,
      );
    }
    // Wi-Fi: a dot's wedge and two arcs out of one point
    const from = Offset(28.33 + 9.67, 13.6);
    const open = math.pi * .5, start = -math.pi / 2 - open / 2;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas
      ..drawArc(
        Rect.fromCircle(center: from, radius: 4.1),
        start,
        open,
        true,
        fill,
      )
      ..drawArc(
        Rect.fromCircle(center: from, radius: 7.4),
        start,
        open,
        false,
        arc,
      )
      ..drawArc(
        Rect.fromCircle(center: from, radius: 12),
        start,
        open,
        false,
        arc,
      );
    const left = 56.0;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(
          left + .5,
          .8,
          left + 25.5,
          13.6,
          const Radius.circular(4),
        ),
        Paint()
          ..color = color.withValues(alpha: .38)
          ..style = PaintingStyle.stroke,
      )
      ..drawRRect(
        RRect.fromLTRBR(
          left + 2,
          2.3,
          left + 24,
          12.1,
          const Radius.circular(2.6),
        ),
        fill,
      )
      ..drawArc(
        const Rect.fromLTWH(left + 25.6, 5, 3, 4.4),
        -math.pi / 2,
        math.pi,
        true,
        Paint()..color = color.withValues(alpha: .45),
      );
  }

  @override
  bool shouldRepaint(_Signal old) => old.color != color;
}

class _Settings extends StatelessWidget {
  const _Settings(this.body);
  final _BodyState body;

  @override
  Widget build(BuildContext context) {
    final dark = phone.dark;
    final ink = dark ? _white : _black;
    final line = BorderSide(color: const Color(0x33888888), width: .5);

    Widget row(
      String label, {
      bool on = false,
      String? value,
      VoidCallback? act,
      bool last = false,
    }) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: act,
      child: Container(
        height: 52,
        margin: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(border: last ? null : Border(bottom: line)),
        child: Row(
          children: [
            Expanded(child: Text(label, style: ui(17, FontWeight.w400, ink))),
            if (on) const Symbol('checkmark.alt', size: 19, color: systemBlue),
            if (value != null)
              Text(
                value,
                style: ui(15, FontWeight.w400, const Color(0xFF8A8A8E)),
              ),
          ],
        ),
      ),
    );

    List<Widget> group(String title, List<Widget> rows) => [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
        child: Text(
          title,
          style: ui(
            15,
            FontWeight.w600,
            dark ? const Color(0xFF98989F) : const Color(0xFF6D6D72),
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1C1C1E) : _white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(children: rows),
      ),
    ];

    return ColoredBox(
      color: dark ? _black : const Color(0xFFF2F2F7),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: phone.safe + const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text('Settings', style: ui(33, FontWeight.w700, ink)),
            ),
            ...group('Appearance', [
              row('Light', on: !dark, act: () => phone.set(dark: false)),
              row(
                'Dark',
                on: dark,
                last: true,
                act: () => phone.set(dark: true),
              ),
            ]),
            ...group('Liquid Glass', [
              for (final l in GlassSetting.values)
                row(
                  l.label,
                  on: phone.look == l,
                  last: l == GlassSetting.values.last,
                  act: () => phone.set(look: l),
                ),
            ]),
            ...group('MoneyQuest', [
              row('Erase app data', last: true, act: body._erase),
            ]),
            ...group('About', [
              row('Model', value: phone.model.label),
              row('iOS', value: '$iosVersion (simulated)', last: true),
            ]),
          ],
        ),
      ),
    );
  }
}

class _AlertRequest {
  _AlertRequest(this.args);
  final Map args;
  final done = Completer<Map<String, Object?>>();
}

/// The system alert, sized as in the Figma kit
class _Alert extends StatefulWidget {
  const _Alert(this.request, {super.key, required this.onGone});
  final _AlertRequest request;
  final VoidCallback onGone;

  @override
  State<_Alert> createState() => _AlertState();
}

class _AlertState extends State<_Alert> with SingleTickerProviderStateMixin {
  late final _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 200),
  )..forward();
  Map get _args => widget.request.args;
  List<Map> get _actions => [
    for (final a in _args['actions'] as List? ?? const []) a as Map,
  ];
  late final _fields = [
    for (final f in _args['textFields'] as List? ?? const [])
      (f as Map, TextEditingController(text: f['initialText'] as String?)),
  ];
  int? _pressed;
  bool _closing = false;

  @override
  void dispose() {
    _in.dispose();
    for (final (_, c) in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  void _close(int index) {
    if (_closing || index < 0 || _actions[index]['enabled'] == false) return;
    _closing = true;
    widget.request.done.complete({
      'index': index,
      'textFields': [for (final (_, c) in _fields) c.text],
    });
    FocusScope.of(context).unfocus();
    _in.reverse().whenComplete(widget.onGone);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final index = switch (event.logicalKey) {
      LogicalKeyboardKey.escape => _actions.indexWhere(
        (a) => a['style'] == 'cancel',
      ),
      LogicalKeyboardKey.enter => _actions.indexWhere(
        (a) => a['preferred'] == true,
      ),
      _ => -1,
    };
    if (index < 0) return KeyEventResult.ignored;
    _close(index);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final dark = _args['isDark'] as bool? ?? phone.dark;
    final ink = dark ? _white : _black;
    final title = _args['title'] as String?;
    final message = _args['message'] as String?;
    final field = dark ? const Color(0x3D787880) : const Color(0x29787880);

    Widget button(int i, Map a) => GestureDetector(
      onTapDown: (_) => setState(() => _pressed = i),
      onTapCancel: () => setState(() => _pressed = null),
      onTapUp: (_) => _close(i),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _pressed == i ? field.withValues(alpha: .34) : field,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          '${a['label']}',
          maxLines: 1,
          style: ui(
            17,
            a['preferred'] == true ? FontWeight.w600 : FontWeight.w500,
            (a['style'] == 'destructive' ? systemRed : ink).withValues(
              alpha: a['enabled'] == false ? .35 : 1,
            ),
          ),
        ),
      ),
    );

    final buttons = [for (final (i, a) in _actions.indexed) button(i, a)];
    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                if (title != null && title.isNotEmpty)
                  Text(
                    title,
                    style: ui(17, FontWeight.w600, ink, height: 22 / 17),
                  ),
                if (message != null && message.isNotEmpty)
                  Text(
                    message,
                    style: ui(13, FontWeight.w400, ink, height: 18 / 13),
                  ),
              ],
            ),
          ),
          if (_fields.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: field,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                children: [
                  for (final (i, (f, c)) in _fields.indexed)
                    Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : const Border(
                                top: BorderSide(
                                  color: Color(0x33888888),
                                  width: .5,
                                ),
                              ),
                      ),
                      child: CupertinoTextField(
                        controller: c,
                        autofocus: i == 0,
                        obscureText: f['obscure'] == true,
                        placeholder: f['placeholder'] as String?,
                        decoration: const BoxDecoration(),
                        padding: EdgeInsets.zero,
                        cursorColor: systemBlue,
                        style: ui(17, FontWeight.w400, ink),
                        placeholderStyle: ui(
                          17,
                          FontWeight.w400,
                          ink.withValues(alpha: .3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (buttons.length == 2)
            Row(
              spacing: 10,
              children: [for (final b in buttons) Expanded(child: b)],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: buttons,
            ),
        ],
      ),
    );

    return Focus(
      autofocus: true,
      onKeyEvent: _key,
      child: AnimatedBuilder(
        animation: _in,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_in.value);
          return ColoredBox(
            color: Color.fromRGBO(0, 0, 0, (dark ? .45 : .2) * t),
            child: Center(
              child: Transform.scale(
                scale: 1.12 - .12 * t,
                child: SizedBox(
                  width: 300,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: GlassPane(
                          look: GlassLook(
                            dark: dark,
                            radius: 34,
                            blur: 14,
                            edge: 22,
                            power: 26,
                            shadow: .25,
                            opacity: t,
                          ),
                        ),
                      ),
                      Opacity(opacity: t, child: child),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
        child: body,
      ),
    );
  }
}
