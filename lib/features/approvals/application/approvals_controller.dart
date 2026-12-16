import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../../chat/data/chat_models.dart';
import '../data/approvals_repository.dart';

/// Antrean persetujuan yang masih menunggu (`GET /approvals?status=PENDING`).
/// Di-refresh saat ada keputusan atau event SSE `approval.*`.
final pendingApprovalsProvider = FutureProvider<List<ApprovalCardData>>((ref) async {
  if (ref.watch(sessionProvider).value == null) return const [];
  return ref.watch(approvalsRepositoryProvider).pending();
});

/// Jumlah untuk badge (0 saat memuat / gagal).
final pendingApprovalCountProvider = Provider<int>((ref) => ref.watch(pendingApprovalsProvider).value?.length ?? 0);

/// Mengirim keputusan ke backend. Dipakai room chat dan layar Persetujuan.
///
/// Kunci idempotensi dibuat SEKALI per persetujuan dan dipakai ulang bila
/// penjual menekan "Setujui" lagi setelah koneksi putus, sehingga backend
/// tidak mengeksekusi aksi dua kali (AGENTS.md §10 butir 9).
class ApprovalDecider {
  ApprovalDecider(this._ref);

  final Ref _ref;
  final _keys = <String, String>{};

  /// Untuk HIGH, panggil hanya SETELAH dialog konfirmasi kedua disetujui
  /// ([ApprovalCard] sudah menanganinya); `confirmed: true` dikirim ke server.
  Future<ApprovalOutcome> approve(ApprovalCardData card) async {
    final key = _keys.putIfAbsent(card.id, newIdempotencyKey);
    final outcome = await _ref.read(approvalsRepositoryProvider).approve(
          card.id,
          idempotencyKey: key,
          confirmed: card.riskLevel.needsDoubleConfirmation,
        );
    _ref.invalidate(pendingApprovalsProvider);
    return outcome;
  }

  Future<ApprovalCardData> edit(ApprovalCardData card, Map<String, int> values) async {
    final updated = await _ref.read(approvalsRepositoryProvider).edit(card.id, values);
    _ref.invalidate(pendingApprovalsProvider);
    return updated;
  }

  Future<void> reject(ApprovalCardData card) async {
    await _ref.read(approvalsRepositoryProvider).reject(card.id);
    _ref.invalidate(pendingApprovalsProvider);
  }
}

final approvalDeciderProvider = Provider<ApprovalDecider>(ApprovalDecider.new);
