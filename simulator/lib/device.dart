/// The simulated device and its settings
library;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const iosVersion = '26.1';

/// Sizes in points, and pixels per point
enum Model {
  pro('iPhone 17 Pro', Size(402, 874), 62, 3),
  max('iPhone 17 Pro Max', Size(440, 956), 62, 3),
  pad('iPad Pro 11-inch', Size(834, 1210), 30, 2);

  const Model(this.label, this.size, this.corner, this.pixels);
  final String label;
  final Size size;
  final double corner, pixels;

  EdgeInsets safe(bool wide) => this == pad
      ? const EdgeInsets.only(top: 24, bottom: 20)
      : wide
      ? const EdgeInsets.fromLTRB(62, 0, 62, 20)
      : const EdgeInsets.only(top: 62, bottom: 34);
}

enum GlassSetting {
  clear('Clear'),
  tinted('Tinted'),
  reduced('Reduce Transparency');

  const GlassSetting(this.label);
  final String label;
  bool get solid => this == GlassSetting.reduced;
}

final phone = Phone();

class Phone extends ChangeNotifier {
  late SharedPreferences _prefs;

  Model model = Model.pro;
  GlassSetting look = GlassSetting.clear;
  bool dark = false, wide = false;

  /// How large the phone is in its window, if there is room for it
  double zoom = 1;

  /// Set when the app picks the color of the clock itself
  bool? statusDark;

  /// The width of the phone's edge
  static const edge = 17.0;
  static Size around(Size screen) =>
      Size(screen.width + edge * 2, screen.height + edge * 2);

  Size get size => wide ? model.size.flipped : model.size;
  EdgeInsets get safe => model.safe(wide);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    model = Model.values.asNameMap()[_prefs.getString('sim.model')] ?? model;
    look =
        GlassSetting.values.asNameMap()[_prefs.getString('sim.look')] ?? look;
    dark = _prefs.getBool('sim.dark') ?? false;
    zoom = _prefs.getDouble('sim.zoom') ?? 1;
  }

  void set({Model? model, GlassSetting? look, bool? dark, bool? wide}) {
    this.model = model ?? this.model;
    this.look = look ?? this.look;
    this.dark = dark ?? this.dark;
    this.wide = wide ?? this.wide;
    _save();
    notifyListeners();
  }

  void _save() {
    _prefs
      ..setString('sim.model', model.name)
      ..setString('sim.look', look.name)
      ..setBool('sim.dark', dark)
      ..setDouble('sim.zoom', zoom);
  }

  /// The window was resized by hand
  void zoomed(double zoom) {
    this.zoom = zoom;
    _save();
  }

  void setStatus(bool? dark) {
    if (dark == statusDark) return;
    statusDark = dark;
    notifyListeners();
  }

  /// Empties the app's storage, which the simulator shares
  Future<void> eraseApp() async {
    await _prefs.clear();
    _save();
  }
}
