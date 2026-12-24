import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/approval_card.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/data/chat_models.dart';
import '../application/approvals_controller.dart';
import 'approval_edit_dialog.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

/// Antrean persetujuan: semua usulan aksi yang masih menunggu keputusan.
class ApprovalsScreen extends ConsumerStatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  ConsumerState<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends ConsumerState<ApprovalsScreen> {
  final _busy = <String>{};

  void _toast(String text, {bool error = false}) => showIkToast(context, text, error: error);

  Future<void> _decide(ApprovalCardData card, {required bool approved}) async {
    if (!_busy.add(card.id)) return;
    setState(() {});
    final decider = ref.read(approvalDeciderProvider);
    try {
      if (approved) {
        final outcome = await decider.approve(card);
        _toast(outcome.summary);
      } else {
        await decider.reject(card);
        _toast('Usulan ditolak.');
      }
      // Kartu yang sama di room chat ikut diperbarui.
      ref.read(chatControllerProvider.notifier).applyApprovalStatus(card.id, approved ? 'APPROVED' : 'REJECTED');
    } on ApiException catch (e) {
      _toast(e.message, error: true);
      if (e.statusCode == 409) ref.invalidate(pendingApprovalsProvider);
    } finally {
      _busy.remove(card.id);
      if (mounted) setState(() {});
    }
  }

  Future<void> _edit(ApprovalCardData card) async {
    final values = await showApprovalEditDialog(context, card);
    if (values == null || !mounted || !_busy.add(card.id)) return;
    setState(() {});
    try {
      final updated = await ref.read(approvalDeciderProvider).edit(card, values);
      ref.read(chatControllerProvider.notifier).replaceApproval(updated);
      if (mounted) _toast('Usulan diubah.');
    } on ApiException catch (e) {
      if (mounted) _toast(e.message, error: true);
      if (e.statusCode == 409) ref.invalidate(pendingApprovalsProvider);
    } finally {
      _busy.remove(card.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final approvals = ref.watch(pendingApprovalsProvider);
    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.approvals),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Persetujuan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(pendingApprovalsProvider.future),
        child: switch (approvals) {
          AsyncData(value: final items) when items.isEmpty => ListView(
              children: const [
                SizedBox(height: AppSpacing.xxl),
                EmptyState(title: 'Tidak ada yang menunggu', subtitle: 'Usulan aksi muncul di sini.'),
              ],
            ),
          AsyncData(value: final items) => ListView.separated(
              padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
              // Baris pertama = kepala antrean, sisanya kartu persetujuan.
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s),
              itemBuilder: (_, index) {
                if (index == 0) return _QueueHeader(count: items.length);
                final card = items[index - 1];
                return ApprovalCard(
                  riskLevel: card.riskLevel,
                  title: card.title,
                  impact: card.impact,
                  affectedMarketplaces: card.affectedMarketplaces,
                  expiryLabel: card.expiresAt == null ? null : formatExpiry(card.expiresAt!),
                  busy: _busy.contains(card.id),
                  onApprove: () => _decide(card, approved: true),
                  onReject: () => _decide(card, approved: false),
                  onEdit: card.editable.isEmpty ? null : () => _edit(card),
                );
              },
            ),
          AsyncError(:final error) => ListView(
              children: [
                const SizedBox(height: AppSpacing.xxl),
                ErrorState(
                  title: 'Gagal memuat',
                  subtitle: error is ApiException ? error.message : 'Cek koneksi, lalu coba lagi.',
                  onRetry: () => ref.invalidate(pendingApprovalsProvider),
                ),
              ],
            ),
          _ => const IkPageSkeleton(),
        },
      ),
    );
  }
}

/// Kepala antrean: jumlah usulan yang menunggu (hanya jumlah isi daftar,
/// bukan angka bisnis). Ikon & warna sama dengan badge "Perlu persetujuan".
class _QueueHeader extends StatelessWidget {
  const _QueueHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Semantics(
      header: true,
      label: '$count usulan menunggu keputusanmu',
      excludeSemantics: true,
      child: Row(
        children: [
          IkIconTile(icon: FLucideIcons.hand, color: c.riskMedium, size: 40),
          const SizedBox(width: AppSpacing.s),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.6,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text('usulan menunggu keputusanmu', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ),
        ],
      ),
    );
  }
}
