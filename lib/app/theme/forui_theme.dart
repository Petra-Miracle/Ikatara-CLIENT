import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../theme.dart';

part 'colors.dart';
part 'style.dart';
part 'typography.dart';

/// Tema Forui Ikatara (Forui 0.25.0). Dibuat dari kerangka `dart run forui init
/// -t router`, lalu disesuaikan: warna TIDAK didefinisikan di sini, melainkan
/// dipetakan dari token [IkateraColors] di `lib/app/theme.dart` (AGENTS.md
/// §11.2), supaya Forui dan widget Material memakai satu sumber warna.
///
/// `style` (radius & ukuran) ada di `style.dart`; ikon memakai Lucide bawaan
/// Forui (`FLucideIcons`).
FThemeData get lightTheme => _build(lightColors);

FThemeData get darkTheme => _build(darkColors);

/// Varian touch (mobile): target sentuh dan ukuran huruf versi sentuh.
const _touch = true;

FThemeData _build(FColors colors) {
  final typography = _typography(colors: colors, touch: _touch);
  return FThemeData(
    colors: colors,
    typography: typography,
    style: _style(colors: colors, typography: typography, touch: _touch),
    touch: _touch,
  );
}

/// Tema Forui yang sesuai dengan kecerahan tema Material saat ini.
FThemeData foruiThemeFor(Brightness brightness) => brightness == Brightness.dark ? darkTheme : lightTheme;
