import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../app/theme.dart';
import '../utils/format.dart';

/// Penanda kecil: ikon + label tanpa latar, supaya wajib tampil tapi tidak
/// bersaing dengan isi kartu.
class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.icon, required this.label, required this.fg, this.semantics});

  final IconData icon;
  final String label;
  final Color fg;
  final String? semantics;

  @override
  Widget build(BuildContext context) => Semantics(
        label: semantics ?? label,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 5),
            Flexible(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: fg))),
          ],
        ),
      );
}

/// Penanda wajib untuk data dari simulator marketplace (AGENTS.md §2.2 butir 6).
class SimulationBadge extends StatelessWidget {
  const SimulationBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: FLucideIcons.flaskConical,
        label: 'Mode simulasi',
        fg: context.ikatara.textSecondary,
        semantics: 'Mode simulasi: data contoh, bukan dari toko asli',
      );
}

/// Penanda data hasil unggah laporan (AGENTS.md §2.3 butir 4).
class ImportedDataBadge extends StatelessWidget {
  const ImportedDataBadge({super.key, required this.uploadedAt});

  final DateTime uploadedAt;

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: FLucideIcons.fileSpreadsheet,
        label: 'Data impor · ${formatShortDate(uploadedAt)}',
        fg: context.ikatara.accentText,
      );
}

/// Label wajib untuk konten promosi buatan AI (AGENTS.md §9.2 butir 6).
class AiContentBadge extends StatelessWidget {
  const AiContentBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: FLucideIcons.bot,
        label: 'Dibuat dengan bantuan AI',
        fg: context.ikatara.secondary,
      );
}

/// Label untuk aksi yang berjalan otomatis karena aturan toko (AGENTS.md §11.1 butir 9).
class AutoByRuleBadge extends StatelessWidget {
  const AutoByRuleBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: FLucideIcons.circleCheckBig,
        label: 'Otomatis sesuai aturanmu',
        fg: context.ikatara.riskLow,
      );
}

/// Label wajib untuk semua angka prediksi (AGENTS.md §11.1 butir 10).
class EstimateBadge extends StatelessWidget {
  const EstimateBadge({super.key});

  @override
  Widget build(BuildContext context) => _SmallBadge(
        icon: FLucideIcons.hourglass,
        label: 'Perkiraan',
        fg: context.ikatara.riskMedium,
      );
}
