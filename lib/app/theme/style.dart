part of 'forui_theme.dart';

/// Gaya dasar Forui (dibuat dari `style.dart` hasil CLI, lalu disesuaikan):
/// * radius mengikuti [AppRadius] (tombol & input 16, seperti layar Masuk),
/// * tinggi field minimal 48dp (target sentuh AGENTS.md §11.1 butir 12).
FStyle _style({required FColors colors, required FTypography typography, required bool touch}) {
  const borderRadius = FBorderRadius(
    sm: BorderRadius.all(Radius.circular(AppRadius.s)),
    md: BorderRadius.all(Radius.circular(AppRadius.m)),
    lg: BorderRadius.all(Radius.circular(AppRadius.m)),
    xl: BorderRadius.all(Radius.circular(AppRadius.l)),
    pill: BorderRadius.all(Radius.circular(AppRadius.pill)),
  );
  return FStyle(
    formFieldStyle: .inherit(colors: colors, typography: typography, touch: touch),
    focusedOutlineStyle: FFocusedOutlineStyle(color: colors.primary, borderRadius: borderRadius.md),
    sizes: FSizes.inherit(touch: touch).copyWith(field: (xs: 40, sm: 44, md: 48, lg: 54), item: 48, tile: 52),
    iconStyle: IconThemeData(color: colors.foreground, size: typography.body.lg.fontSize),
    tappableStyle: FTappableStyle(),
    borderRadius: borderRadius,
  );
}
