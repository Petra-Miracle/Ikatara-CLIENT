import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/production_repository.dart';

/// Rencana produksi yang belum selesai.
class ProductionPlansController extends AsyncNotifier<List<ProductionPlan>> {
  ProductionRepository get _repo => ref.read(productionRepositoryProvider);

  @override
  Future<List<ProductionPlan>> build() async {
    if (ref.watch(currentUserProvider) == null) return const [];
    return _repo.list();
  }

  /// Simpan rencana dari kartu prediksi. Mengembalikan kalimat ringkasan dari server.
  Future<String> create(String productId, {int? quantity}) async {
    final created = await _repo.create(productId, quantity: quantity);
    final current = state.value;
    if (current != null) state = AsyncData([...current, created.plan]..sort((a, b) => a.startBy.compareTo(b.startBy)));
    return created.summary;
  }

  /// Ubah status; selesai/dibatalkan hilang dari daftar. Dikembalikan bila server menolak.
  Future<void> setStatus(ProductionPlan plan, PlanStatus status) async {
    final previous = state.value;
    if (previous == null) return;
    final open = status == PlanStatus.notStarted || status == PlanStatus.inProgress;
    state = AsyncData([
      for (final p in previous)
        if (p.id != plan.id) p else if (open) p.copyWith(status: status),
    ]);
    try {
      await _repo.setStatus(plan.id, status);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final productionPlansProvider =
    AsyncNotifierProvider<ProductionPlansController, List<ProductionPlan>>(ProductionPlansController.new);
