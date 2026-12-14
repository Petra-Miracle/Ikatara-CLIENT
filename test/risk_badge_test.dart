import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/risk_level.dart';
import 'package:ikatara/core/widgets/risk_badge.dart';

import 'helpers.dart';

void main() {
  for (final dark in [false, true]) {
    final c = dark ? IkateraColors.dark : IkateraColors.light;
    final cases = {
      RiskLevel.low: ('Otomatis', 'Risiko rendah', c.riskLow),
      RiskLevel.medium: ('Perlu persetujuan', 'Risiko sedang', c.riskMedium),
      RiskLevel.high: ('Konfirmasi ganda', 'Risiko tinggi', c.riskHigh),
    };

    for (final entry in cases.entries) {
      testWidgets('RiskBadge ${entry.key.name} (${dark ? 'gelap' : 'terang'}): warna + ikon + label', (tester) async {
        final (label, semantics, fg) = entry.value;
        await tester.pumpWidget(wrap(RiskBadge(level: entry.key), dark: dark));

        // Gaya teks berasal dari FBadge (DefaultTextStyle), jadi cek hasil render.
        final style = tester.renderObject<RenderParagraph>(find.text(label)).text.style;
        expect(style?.color, fg);
        expect(style?.fontSize, greaterThanOrEqualTo(14));

        final icon = tester.widget<Icon>(find.byType(Icon));
        expect(icon.icon, RiskBadge.iconFor(entry.key));
        expect(icon.color, fg);

        expect(find.bySemanticsLabel(RegExp(semantics)), findsOneWidget);
      });
    }
  }

  test('RiskLevel.fromApi memetakan nilai backend', () {
    expect(RiskLevel.fromApi('LOW'), RiskLevel.low);
    expect(RiskLevel.fromApi('MEDIUM'), RiskLevel.medium);
    expect(RiskLevel.fromApi('HIGH'), RiskLevel.high);
    expect(() => RiskLevel.fromApi('CRITICAL'), throwsFormatException);
  });
}
