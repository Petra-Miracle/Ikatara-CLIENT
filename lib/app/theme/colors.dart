part of 'forui_theme.dart';

/// Pemetaan token Ikatera → `FColors`. Tidak ada kode warna baru di file ini.
FColors _fromIkatera(IkateraColors c, Brightness brightness) => FColors(
  brightness: brightness,
  // Ikon status bar gelap di tema terang, terang di tema gelap.
  systemOverlayStyle: brightness == Brightness.light ? .dark : .light,
  barrier: brightness == Brightness.light ? BarrierColors.light : BarrierColors.dark,
  background: c.bg,
  foreground: c.textPrimary,
  primary: c.primary,
  primaryForeground: c.onPrimary,
  secondary: c.surfaceMuted,
  secondaryForeground: c.textPrimary,
  muted: c.surfaceMuted,
  mutedForeground: c.textSecondary,
  destructive: c.riskHigh,
  destructiveForeground: c.onPrimary,
  error: c.riskHigh,
  errorForeground: c.onPrimary,
  card: c.surface,
  border: c.border,
  // Token tambahan Ikatera (risiko, marketplace, dst.) ikut di FColors supaya
  // bisa diakses lewat `context.theme.colors.app`.
  extensions: [c],
);

final FColors lightColors = _fromIkatera(IkateraColors.light, Brightness.light);

final FColors darkColors = _fromIkatera(IkateraColors.dark, Brightness.dark);

/// Akses token Ikatera dari tema Forui:
///
/// ```dart
/// final risk = context.theme.colors.app.riskHigh;
/// ```
extension FColorsExtensions on FColors {
  IkateraColors get app => extension<IkateraColors>();
}
