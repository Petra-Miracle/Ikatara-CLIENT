import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_theme.dart';

void main() {
  test('warna Forui dipetakan dari token Ikatera (terang & gelap)', () {
    for (final (theme, tokens) in [(lightTheme, IkateraColors.light), (darkTheme, IkateraColors.dark)]) {
      final c = theme.colors;
      expect(c.background, tokens.bg);
      expect(c.foreground, tokens.textPrimary);
      expect(c.primary, tokens.primary);
      expect(c.primaryForeground, tokens.onPrimary);
      expect(c.card, tokens.surface);
      expect(c.border, tokens.border);
      expect(c.error, tokens.riskHigh);
      expect(c.app, tokens);
    }
  });

  test('semua ukuran teks Forui minimal 14sp', () {
    for (final theme in [lightTheme, darkTheme]) {
      for (final t in [theme.typography.display, theme.typography.body]) {
        for (final s in [t.xs3, t.xs2, t.xs, t.sm, t.md, t.lg, t.xl]) {
          expect(s.fontSize, greaterThanOrEqualTo(minFontSize));
        }
        expect(t.fontFamily, AppTheme.fontFamily);
      }
    }
  });

  testWidgets('FTheme mengikuti kecerahan tema Material', (tester) async {
    late FThemeData seen;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        builder: (context, child) => FTheme(data: foruiThemeFor(Theme.brightnessOf(context)), child: child!),
        home: Builder(
          builder: (context) {
            seen = context.theme;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.colors.brightness, Brightness.dark);
    expect(seen.colors.app, IkateraColors.dark);
  });
}
