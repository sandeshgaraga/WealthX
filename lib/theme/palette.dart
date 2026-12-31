/// MoneyQuest colors, taken from the CapitalIQ site
library;

import 'package:flutter/material.dart';

@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.dark,
    required this.skyTop,
    required this.skyBottom,
    required this.wave,
    required this.card,
    required this.line,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.soft,
    required this.hero,
  });

  final bool dark;

  /// Page background, top to bottom
  final Color skyTop, skyBottom;

  /// Waves and coins drawn over the page background
  final Color wave;
  final Color card, line, ink, muted;

  /// Text-safe accent, and the color of text on top of it
  final Color accent, onAccent;

  /// Pale accent for icon tiles and tracks
  final Color soft;

  /// Gradient behind white text on feature cards
  final List<Color> hero;

  Color get good => dark ? const Color(0xFF4ADE9C) : const Color(0xFF0B7A4B);
  Color get bad => dark ? const Color(0xFFFF8A8A) : const Color(0xFFC42B3A);

  static const _blue = Palette(
    dark: false,
    skyTop: Color(0xFFBFE9FF),
    skyBottom: Color(0xFFF4FBFF),
    wave: Color(0xFF35B1FF),
    card: Color(0xFFFFFFFF),
    line: Color(0xFFD5ECF9),
    ink: Color(0xFF00337C),
    muted: Color(0xFF47607F),
    accent: Color(0xFF0A5CB8),
    onAccent: Color(0xFFFFFFFF),
    soft: Color(0xFFE0F3FF),
    hero: [Color(0xFF1478D8), Color(0xFF0A5CB8), Color(0xFF00337C)],
  );

  static const _blueDark = Palette(
    dark: true,
    skyTop: Color(0xFF0D3F7D),
    skyBottom: Color(0xFF071426),
    wave: Color(0xFF35B1FF),
    card: Color(0xFF0E2442),
    line: Color(0xFF1F3F66),
    ink: Color(0xFFE6F4FF),
    muted: Color(0xFF9DB7D1),
    accent: Color(0xFF5BBCF8),
    onAccent: Color(0xFF00224F),
    soft: Color(0xFF143861),
    hero: [Color(0xFF1666B8), Color(0xFF0D4A94), Color(0xFF082B5C)],
  );

  Palette _tint({
    Color? skyTop,
    Color? skyBottom,
    Color? wave,
    Color? card,
    Color? line,
    Color? ink,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? soft,
    List<Color>? hero,
  }) => Palette(
    dark: dark,
    skyTop: skyTop ?? this.skyTop,
    skyBottom: skyBottom ?? this.skyBottom,
    wave: wave ?? this.wave,
    card: card ?? this.card,
    line: line ?? this.line,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    soft: soft ?? this.soft,
    hero: hero ?? this.hero,
  );

  /// The palette for a shop theme. Midnight is dark whatever the setting.
  static Palette of(String theme, {required bool dark}) {
    switch (theme) {
      case 'dark':
        return _blueDark._tint(
          skyTop: const Color(0xFF101B45),
          skyBottom: const Color(0xFF04060F),
          wave: const Color(0xFF6C8CFF),
          card: const Color(0xFF10172F),
          line: const Color(0xFF26315A),
          soft: const Color(0xFF1C2750),
          accent: const Color(0xFF8FA8FF),
          onAccent: const Color(0xFF0A1238),
          hero: const [Color(0xFF3B4FC4), Color(0xFF252F86), Color(0xFF10164A)],
        );
      case 'pastel':
        return dark
            ? _blueDark._tint(
                skyTop: const Color(0xFF4A2F63),
                skyBottom: const Color(0xFF170F20),
                wave: const Color(0xFFE3A6F2),
                card: const Color(0xFF2A1D38),
                line: const Color(0xFF473259),
                ink: const Color(0xFFF9ECFF),
                muted: const Color(0xFFC6AFD6),
                accent: const Color(0xFFE2A9F3),
                onAccent: const Color(0xFF36114A),
                soft: const Color(0xFF402B54),
                hero: const [
                  Color(0xFF9A4FA8),
                  Color(0xFF713A93),
                  Color(0xFF43225F),
                ],
              )
            : _blue._tint(
                skyTop: const Color(0xFFF3DAFA),
                skyBottom: const Color(0xFFFFF7FC),
                wave: const Color(0xFFD98BEA),
                line: const Color(0xFFF0DDF4),
                ink: const Color(0xFF4B1F63),
                muted: const Color(0xFF745A82),
                accent: const Color(0xFF8A3BA4),
                soft: const Color(0xFFF8E6FC),
                hero: const [
                  Color(0xFFB34FB4),
                  Color(0xFF8A3BA4),
                  Color(0xFF55267A),
                ],
              );
      case 'mint':
        return dark
            ? _blueDark._tint(
                skyTop: const Color(0xFF0C5149),
                skyBottom: const Color(0xFF051715),
                wave: const Color(0xFF4FD8B4),
                card: const Color(0xFF0C2A27),
                line: const Color(0xFF1B4A44),
                ink: const Color(0xFFE4FFF7),
                muted: const Color(0xFF9CC7BD),
                accent: const Color(0xFF5FDDBB),
                onAccent: const Color(0xFF00382D),
                soft: const Color(0xFF13443D),
                hero: const [
                  Color(0xFF12806C),
                  Color(0xFF0B5F55),
                  Color(0xFF06403C),
                ],
              )
            : _blue._tint(
                skyTop: const Color(0xFFBFF0E2),
                skyBottom: const Color(0xFFF4FEFA),
                wave: const Color(0xFF2FC49B),
                line: const Color(0xFFCFEEE5),
                ink: const Color(0xFF064A42),
                muted: const Color(0xFF456B64),
                accent: const Color(0xFF0B7466),
                soft: const Color(0xFFDDF7EF),
                hero: const [
                  Color(0xFF12806C),
                  Color(0xFF0B6A5D),
                  Color(0xFF064A42),
                ],
              );
      case 'gold':
        return dark
            ? _blueDark._tint(
                skyTop: const Color(0xFF5A430E),
                skyBottom: const Color(0xFF171104),
                wave: const Color(0xFFFFD25E),
                card: const Color(0xFF2A210C),
                line: const Color(0xFF4B3C18),
                ink: const Color(0xFFFFF5DC),
                muted: const Color(0xFFCDBB8E),
                accent: const Color(0xFFFFCF57),
                onAccent: const Color(0xFF3B2A00),
                soft: const Color(0xFF453614),
                hero: const [
                  Color(0xFF936A0C),
                  Color(0xFF6F4E08),
                  Color(0xFF453004),
                ],
              )
            : _blue._tint(
                skyTop: const Color(0xFFFFE9AE),
                skyBottom: const Color(0xFFFFFBF0),
                wave: const Color(0xFFF2B51D),
                line: const Color(0xFFF3E4BC),
                ink: const Color(0xFF4F3800),
                muted: const Color(0xFF736038),
                accent: const Color(0xFF8A6100),
                soft: const Color(0xFFFFF1CD),
                hero: const [
                  Color(0xFF9A6E05),
                  Color(0xFF7E5800),
                  Color(0xFF4F3800),
                ],
              );
      default:
        return dark ? _blueDark : _blue;
    }
  }

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      t < .5 || other == null ? this : other;
}

extension PaletteContext on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

ThemeData questTheme(String theme, Brightness brightness) {
  final dark = brightness == Brightness.dark || theme == 'dark';
  final p = Palette.of(theme, dark: dark);
  final base = ThemeData(brightness: dark ? Brightness.dark : Brightness.light);
  return base.copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: base.brightness,
    ).copyWith(primary: p.accent, onPrimary: p.onAccent, surface: p.card),
    scaffoldBackgroundColor: p.skyBottom,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    extensions: [p],
  );
}

/// Type sizes. Compact on purpose.
abstract final class T {
  static const title = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
    height: 1.15,
  );
  static const heading = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    letterSpacing: -.2,
    height: 1.25,
  );
  static const label = TextStyle(
    letterSpacing: 0,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const body = TextStyle(letterSpacing: 0, fontSize: 15, height: 1.4);
  static const small = TextStyle(letterSpacing: 0, fontSize: 13, height: 1.35);
}
