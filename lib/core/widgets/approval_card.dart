import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/assets.dart';

import '../../app/theme.dart';
import '../marketplace.dart';
import '../risk_level.dart';
import 'high_risk_confirm_dialog.dart';
import 'ik_ui.dart';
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
    HapticFeedback.mediumImpact();
    onApprove();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final riskFg = RiskBadge.fgFor(c, riskLevel);
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);

    return IkCard(
      borderColor: decision == null && riskLevel.needsDoubleConfirmation ? riskFg : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RiskBadge(level: riskLevel),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3, color: c.textPrimary)),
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
          if (impact.isNotEmpty) ...[const SizedBox(height: 6), Text(impact, style: secondary.copyWith(height: 1.5))],
          if (affectedMarketplaces.isNotEmpty) ...[
            const SizedBox(height: 10),
            Semantics(label: 'Toko terdampak', child: MarketplaceChipList(marketplaces: affectedMarketplaces)),
          ],
          if (timeLabel != null || expiryLabel != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (timeLabel != null) Text(timeLabel!, style: secondary),
                if (expiryLabel != null) Text(expiryLabel!, style: secondary),
              ],
            ),
          ],
          const SizedBox(height: 14),
          if (decision != null)
            _DecisionRow(decision: decision!)
          else ...[
            // Satu aksi utama selebar kartu; pilihan lain di bawahnya. Tiga
            // tombol sebaris terlalu sempit di HP kecil atau teks besar.
            SizedBox(
              width: double.infinity,
              child: IkButton(
                onPressed: busy ? null : () => _handleApprove(context),
                loading: busy,
                child: const Text('Setujui'),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (onEdit != null) ...[
                  Expanded(
                    child: IkButton(variant: IkButtonVariant.outline, onPressed: busy ? null : onEdit, child: const Text('Ubah')),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: IkButton(variant: IkButtonVariant.outline, onPressed: busy ? null : onReject, child: const Text('Tolak')),
                ),
              ],
            ),
          ],
          if (onOpenConversation != null) ...[
            const SizedBox(height: 4),
            IkButton(variant: IkButtonVariant.ghost, onPressed: onOpenConversation, child: const Text('Lihat di percakapan')),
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
        ? (FLucideIcons.clock, 'Kedaluwarsa')
        : decision.approved
            ? (FLucideIcons.check, 'Disetujui')
            : (FLucideIcons.x, 'Ditolak');
    return Row(
      children: [
        Icon(icon, size: 18, color: fg),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg))),
      ],
    );
  }
}
