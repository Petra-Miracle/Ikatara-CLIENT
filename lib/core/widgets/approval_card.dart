import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';
import '../marketplace.dart';
import '../risk_level.dart';
import 'high_risk_confirm_dialog.dart';
import 'marketplace_chip.dart';
import 'risk_badge.dart';

/// Kartu persetujuan (di chat & antrean). Tombol: Setujui / Ubah / Tolak.
/// Untuk risiko TINGGI, "Setujui" selalu memunculkan dialog konfirmasi kedua
/// sebelum [onApprove] dipanggil. Keputusan akhir tetap dicek ulang backend.
class ApprovalCard extends StatelessWidget {
  const ApprovalCard({
    super.key,
    required this.riskLevel,
    required this.title,
    required this.impact,
    required this.onApprove,
    required this.onReject,
    this.steps = const [],
    this.affectedMarketplaces = const [],
    this.timeLabel,
    this.expiryLabel,
    this.onEdit,
    this.onOpenConversation,
    this.busy = false,
    this.decision,
  });

  final RiskLevel riskLevel;
  final String title;

  /// Dampak dalam bahasa awam dari backend, mis. "Stok Selendang 3 → 1 di 3 toko".
  final String impact;

  /// Rencana bernomor (opsional).
  final List<String> steps;
  final List<Marketplace> affectedMarketplaces;
  final String? timeLabel;
  final String? expiryLabel;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback? onEdit;

  /// "Lihat di percakapan" (dipakai di antrean persetujuan).
  final VoidCallback? onOpenConversation;

  /// Saat true, tombol dinonaktifkan untuk mencegah klik ganda.
  final bool busy;

  /// Bila sudah diputuskan, tombol diganti status (mis. "Disetujui").
  final ApprovalDecisionView? decision;

  Future<void> _handleApprove(BuildContext context) async {
    if (riskLevel.needsDoubleConfirmation) {
      final confirmed = await showHighRiskConfirmDialog(context, title: title, impact: impact);
      if (!confirmed) return;
    }
    onApprove();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final riskFg = RiskBadge.fgFor(c, riskLevel);
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: decision == null ? riskFg : c.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RiskBadge(level: riskLevel),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 22, child: Text('${i + 1}.', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary))),
                    Expanded(child: Text(steps[i], style: const TextStyle(fontSize: 14))),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Text(impact, style: secondary),
          if (affectedMarketplaces.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Toko terdampak', style: secondary),
            const SizedBox(height: 6),
            MarketplaceChipList(marketplaces: affectedMarketplaces),
          ],
          if (timeLabel != null || expiryLabel != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (timeLabel != null) Text(timeLabel!, style: secondary),
                if (expiryLabel != null)
                  Text(expiryLabel!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.riskHigh)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (decision != null)
            _DecisionRow(decision: decision!)
          else ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : () => _handleApprove(context),
                    child: const Text('Setujui'),
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(onPressed: busy ? null : onEdit, child: const Text('Ubah'))),
                ],
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(onPressed: busy ? null : onReject, child: const Text('Tolak'))),
              ],
            ),
          ],
          if (onOpenConversation != null) ...[
            const SizedBox(height: 4),
            TextButton(onPressed: onOpenConversation, child: const Text('Lihat di percakapan')),
          ],
        ],
      ),
    );
  }
}

/// Hasil keputusan yang ditampilkan menggantikan tombol.
class ApprovalDecisionView {
  const ApprovalDecisionView.approved()
      : approved = true,
        expired = false;
  const ApprovalDecisionView.rejected()
      : approved = false,
        expired = false;

  /// Lewat 24 jam tanpa keputusan: tidak bisa disetujui lagi.
  const ApprovalDecisionView.expired()
      : approved = false,
        expired = true;

  final bool approved;
  final bool expired;
}

class _DecisionRow extends StatelessWidget {
  const _DecisionRow({required this.decision});

  final ApprovalDecisionView decision;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final fg = decision.approved ? c.riskLow : c.textSecondary;
    final (IconData icon, String label) = decision.expired
        ? (LucideIcons.clock, 'Kedaluwarsa, minta agen menyiapkan ulang')
        : decision.approved
            ? (LucideIcons.check, 'Disetujui')
            : (LucideIcons.x, 'Ditolak');
    return Row(
      children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg))),
      ],
    );
  }
}
