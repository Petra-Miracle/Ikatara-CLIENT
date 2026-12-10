import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/approval_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/data/chat_models.dart';
import '../application/approvals_controller.dart';

/// Antrean persetujuan: semua usulan aksi yang masih menunggu keputusan.
class ApprovalsScreen extends ConsumerStatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  ConsumerState<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends ConsumerState<ApprovalsScreen> {
  final _busy = <String>{};

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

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
        _toast('Usulan ditolak. Tidak ada yang diubah.');
      }
      // Kartu yang sama di room chat ikut diperbarui.
      ref.read(chatControllerProvider.notifier).applyApprovalStatus(card.id, approved ? 'APPROVED' : 'REJECTED');
    } on ApiException catch (e) {
      _toast(e.message);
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
      appBar: AppBar(title: const Text('Persetujuan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(pendingApprovalsProvider.future),
        child: switch (approvals) {
          AsyncData(value: final items) when items.isEmpty => ListView(
              children: const [
                SizedBox(height: 80),
                EmptyState(title: 'Tidak ada yang menunggu', subtitle: 'Usulan aksi dari Ikatera akan muncul di sini.'),
              ],
            ),
          AsyncData(value: final items) => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final card = items[i];
                return ApprovalCard(
                  riskLevel: card.riskLevel,
                  title: card.title,
                  impact: card.impact,
                  affectedMarketplaces: card.affectedMarketplaces,
                  expiryLabel: card.expiresAt == null ? null : formatExpiry(card.expiresAt!),
                  busy: _busy.contains(card.id),
                  onApprove: () => _decide(card, approved: true),
                  onReject: () => _decide(card, approved: false),
                );
              },
            ),
          AsyncError(:final error) => ListView(
              children: [
                const SizedBox(height: 80),
                ErrorState(
                  title: 'Antrean belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Periksa koneksi lalu coba lagi.',
                  onRetry: () => ref.invalidate(pendingApprovalsProvider),
                ),
              ],
            ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
