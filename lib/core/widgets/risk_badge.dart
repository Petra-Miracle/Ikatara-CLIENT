import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../risk_level.dart';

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
        RiskLevel.low => LucideIcons.circleCheckBig,
        RiskLevel.medium => LucideIcons.hand,
        RiskLevel.high => LucideIcons.shieldAlert,
      };

  /// Warna depan risiko dari tema aktif (terang/gelap).
  static Color fgFor(IkateraColors c, RiskLevel level) => switch (level) {
        RiskLevel.low => c.riskLow,
        RiskLevel.medium => c.riskMedium,
        RiskLevel.high => c.riskHigh,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final fg = fgFor(c, level);
    return Semantics(
      label: semanticsFor(level),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: c.tint(fg), borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconFor(level), size: 16, color: fg),
            const SizedBox(width: 6),
            Text(labelFor(level), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
          ],
        ),
      ),
    );
  }
}
