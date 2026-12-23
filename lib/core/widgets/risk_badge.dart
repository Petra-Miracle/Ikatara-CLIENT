import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../app/theme.dart';
import '../risk_level.dart';
import 'ik_ui.dart';

/// Badge tingkat risiko: SELALU warna + ikon + label (tidak hanya warna),
/// supaya tetap terbaca oleh pengguna buta warna dan pembaca layar.
class RiskBadge extends StatelessWidget {
  const RiskBadge({super.key, required this.level});

  final RiskLevel level;

  static String labelFor(RiskLevel level) => switch (level) {
        RiskLevel.low => 'Otomatis',
        RiskLevel.medium => 'Perlu persetujuan',
        RiskLevel.high => 'Konfirmasi ganda',
      };

  /// Label untuk pembaca layar (menyebut tingkat risikonya secara eksplisit).
  static String semanticsFor(RiskLevel level) => switch (level) {
        RiskLevel.low => 'Risiko rendah: ${labelFor(level)}',
        RiskLevel.medium => 'Risiko sedang: ${labelFor(level)}',
        RiskLevel.high => 'Risiko tinggi: ${labelFor(level)}',
      };

  static IconData iconFor(RiskLevel level) => switch (level) {
        RiskLevel.low => FLucideIcons.circleCheckBig,
        RiskLevel.medium => FLucideIcons.hand,
        RiskLevel.high => FLucideIcons.shieldAlert,
      };

  /// Warna depan risiko dari tema aktif (terang/gelap).
  static Color fgFor(IkataraColors c, RiskLevel level) => switch (level) {
        RiskLevel.low => c.riskLow,
        RiskLevel.medium => c.riskMedium,
        RiskLevel.high => c.riskHigh,
      };

  @override
  Widget build(BuildContext context) {
    return IkBadge(
      icon: iconFor(level),
      label: labelFor(level),
      fg: fgFor(context.ikatara, level),
      semantics: semanticsFor(level),
      bold: true,
    );
  }
}
