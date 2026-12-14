part of 'forui_theme.dart';

/// Ukuran teks terkecil yang boleh tampil (AGENTS.md §11.1 butir 12).
const double minFontSize = 14;

/// Tipografi Forui dengan font Plus Jakarta Sans. Ukuran bawaan Forui untuk
/// `xs3`/`xs2`/`xs` ada yang 8–12sp, jadi semuanya dinaikkan ke minimal 14sp.
FTypography _typography({required FColors colors, required bool touch}) {
  final typeface = _clampSmall(
    FTypeface.inherit(colors: colors, touch: touch, fontFamily: AppTheme.fontFamily),
  );
  return FTypography(display: typeface, body: typeface);
}

FTypeface _clampSmall(FTypeface t) {
  TextStyle up(TextStyle s) => s.copyWith(fontSize: math.max(s.fontSize ?? minFontSize, minFontSize));
  return t.copyWith(xs3: up(t.xs3), xs2: up(t.xs2), xs: up(t.xs), sm: up(t.sm));
}
