import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../theme.dart';

part 'colors.dart';
part 'style.dart';
part 'typography.dart';

/// Tema Forui Ikatara (Forui 0.25.0). Dibuat dari kerangka `dart run forui init
/// -t router`, lalu disesuaikan: warna TIDAK didefinisikan di sini, melainkan
/// dipetakan dari token [IkataraColors] di `lib/app/theme.dart` (AGENTS.md
/// §11.2), supaya Forui dan widget Material memakai satu sumber warna.
///
/// `style` (radius & ukuran) ada di `style.dart`; ikon memakai Lucide bawaan
/// Forui (`FLucideIcons`).
FThemeData get lightTheme => _build(lightColors);

FThemeData get darkTheme => _build(darkColors);

/// Jalur sakelar saat mati. Bawaannya (`surfaceMuted`) nyaris tak terlihat di
/// atas kartu; kontras komponen minimal 3:1 (WCAG 1.4.11).
Color switchOffColor(FColors colors) => Color.alphaBlend(
  colors.app.textSecondary.withValues(alpha: colors.brightness == Brightness.light ? 0.7 : 0.6),
  colors.app.surface,
);

/// Varian touch (mobile): target sentuh dan ukuran huruf versi sentuh.
const _touch = true;

FThemeData _build(FColors colors) {
  final typography = _typography(colors: colors, touch: _touch);
  final style = _style(colors: colors, typography: typography, touch: _touch);
  return FThemeData(
    colors: colors,
    typography: typography,
    style: style,
    switchStyle: .inherit(colors: colors.copyWith(secondary: switchOffColor(colors)), style: style),
    touch: _touch,
  );
}

/// Tema Forui yang sesuai dengan kecerahan tema Material saat ini.
FThemeData foruiThemeFor(Brightness brightness) => brightness == Brightness.dark ? darkTheme : lightTheme;
