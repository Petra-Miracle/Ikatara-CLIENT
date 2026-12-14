import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';

/// Rasio kontras WCAG 2.x.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, c, brightness) in [
    ('terang', IkateraColors.light, Brightness.light),
    ('gelap', IkateraColors.dark, Brightness.dark),
  ]) {
    group('kontras WCAG AA ($name)', () {
      // Setiap pasangan teks/latar yang benar-benar dipakai di UI.
      final pairs = <String, (Color, Color)>{
        'textPrimary/bg': (c.textPrimary, c.bg),
        'textPrimary/surface': (c.textPrimary, c.surface),
        'textPrimary/surfaceMuted': (c.textPrimary, c.surfaceMuted),
        'textPrimary/userBubble': (c.textPrimary, c.userBubble),
        'textSecondary/bg': (c.textSecondary, c.bg),
        'textSecondary/surface': (c.textSecondary, c.surface),
        'textSecondary/surfaceMuted': (c.textSecondary, c.surfaceMuted),
        'primary/surface (tautan)': (c.primary, c.surface),
        'primary/bg': (c.primary, c.bg),
        'textPrimary/tint(primary) (chip terpilih, notifikasi pesanan)': (c.textPrimary, c.tint(c.primary)),
        'onPrimary/primary (tombol)': (c.onPrimary, c.primary),
        'onPrimary/riskHigh (tombol dialog HIGH)': (c.onPrimary, c.riskHigh),
        'secondary/tint(secondary) (badge simulasi)': (c.secondary, c.tint(c.secondary)),
        'accentText/tint(accentText) (badge impor)': (c.accentText, c.tint(c.accentText)),
        'accentText/surface': (c.accentText, c.surface),
        'riskLow/tint': (c.riskLow, c.tint(c.riskLow)),
        'riskMedium/tint': (c.riskMedium, c.tint(c.riskMedium)),
        'riskHigh/tint': (c.riskHigh, c.tint(c.riskHigh)),
        'riskLow/surface': (c.riskLow, c.surface),
        'riskMedium/surface': (c.riskMedium, c.surface),
        'riskHigh/surface': (c.riskHigh, c.surface),
        'surface/riskMedium (badge drawer)': (c.surface, c.riskMedium),
        'surface/riskHigh (badge lonceng)': (c.surface, c.riskHigh),
        'bg/textPrimary (snackbar)': (c.bg, c.textPrimary),
      };
      for (final MapEntry(key: label, value: (fg, bg)) in pairs.entries) {
        test(label, () => expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: label));
      }

      test('gradasi teks sapaan: setiap titik warna ≥4,5 di atas bg', () {
        for (final stop in BrandGradient.forText(brightness).colors) {
          expect(contrast(stop, c.bg), greaterThanOrEqualTo(4.5), reason: stop.toString());
        }
      });

      test('ikon (non-teks) ≥3:1 di latarnya', () {
        expect(contrast(c.primary, c.surfaceMuted), greaterThanOrEqualTo(3));
        expect(contrast(c.primary, c.tint(c.primary)), greaterThanOrEqualTo(3));
      });

      test('titik chip & seri grafik terlihat (≥3) di atas surface dan bg', () {
        for (final dot in [c.seriesShopee, c.seriesTokopedia, c.seriesTiktok, c.seriesTotal, c.forecast]) {
          expect(contrast(dot, c.surface), greaterThanOrEqualTo(3), reason: dot.toString());
          expect(contrast(dot, c.bg), greaterThanOrEqualTo(3), reason: dot.toString());
        }
      });

      test('label "Perkiraan" & indikator naik/turun lolos AA sebagai teks', () {
        for (final fg in [c.forecast, c.positive, c.negative]) {
          expect(contrast(fg, c.surface), greaterThanOrEqualTo(4.5), reason: fg.toString());
        }
      });

      test('seri marketplace berbeda satu sama lain dan tidak memakai warna risiko', () {
        final series = {c.seriesShopee, c.seriesTokopedia, c.seriesTiktok, c.seriesTotal, c.forecast};
        expect(series, hasLength(5));
        for (final risk in [c.riskLow, c.riskMedium, c.riskHigh]) {
          expect(series.contains(risk), isFalse);
        }
      });
    });
  }

  test('nilai token sesuai AGENTS.md §11.2', () {
    expect(IkateraColors.light.primary, const Color(0xFF2B67E3));
    expect(IkateraColors.dark.primary, const Color(0xFF46A4E8));
    expect(IkateraColors.light.riskHigh, const Color(0xFFB3261E));
    expect(IkateraColors.dark.riskLow, const Color(0xFF2DD4A7));
    expect(BrandGradient.linear.colors, const [Color(0xFF46A4E8), Color(0xFF4E48DC), Color(0xFFEE762F)]);
  });
}
