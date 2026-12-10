import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../utils/format.dart';

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.icon, required this.label, required this.fg, this.semantics});

  final IconData icon;
  final String label;
  final Color fg;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      label: semantics ?? label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.tint(fg), borderRadius: BorderRadius.circular(AppRadius.pill)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Penanda wajib untuk data dari simulator marketplace (AGENTS.md §2.2 butir 6).
class SimulationBadge extends StatelessWidget {
  const SimulationBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: LucideIcons.flaskConical,
        label: 'Mode simulasi',
        fg: context.ikatera.secondary,
        semantics: 'Mode simulasi: data contoh, bukan dari toko asli',
      );
}

/// Penanda data hasil unggah laporan (AGENTS.md §2.3 butir 4).
class ImportedDataBadge extends StatelessWidget {
  const ImportedDataBadge({super.key, required this.uploadedAt});

  final DateTime uploadedAt;

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: LucideIcons.fileSpreadsheet,
        label: 'Data impor · ${formatShortDate(uploadedAt)}',
        fg: context.ikatera.accentText,
      );
}

/// Label wajib untuk konten promosi buatan AI (AGENTS.md §9.2 butir 6).
class AiContentBadge extends StatelessWidget {
  const AiContentBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: LucideIcons.bot,
        label: 'Dibuat dengan bantuan AI',
        fg: context.ikatera.secondary,
      );
}

/// Label untuk aksi yang berjalan otomatis karena aturan toko (AGENTS.md §11.1 butir 9).
class AutoByRuleBadge extends StatelessWidget {
  const AutoByRuleBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: LucideIcons.circleCheckBig,
        label: 'Otomatis sesuai aturanmu',
        fg: context.ikatera.riskLow,
      );
}

/// Label wajib untuk semua angka prediksi (AGENTS.md §11.1 butir 10).
class EstimateBadge extends StatelessWidget {
  const EstimateBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: LucideIcons.hourglass,
        label: 'Perkiraan',
        fg: context.ikatera.riskMedium,
      );
}
