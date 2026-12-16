import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/json.dart';
import '../../auth/application/session_controller.dart';
import '../data/rules_repository.dart';

/// Aturan toko + tingkat otonomi milik penjual. Perubahan langsung tampil
/// (optimistis) lalu dikembalikan bila server menolak; pemanggil menampilkan pesannya.
class StoreRulesController extends AsyncNotifier<RulesOverview> {
  RulesRepository get _repo => ref.read(rulesRepositoryProvider);

  @override
  Future<RulesOverview> build() async {
    if (ref.watch(currentUserProvider) == null) {
      return const RulesOverview(autonomy: AutonomyLevel.alwaysAsk, rules: []);
    }
    return _repo.overview();
  }

  RulesOverview? get _current => state.value;

  Future<void> _optimistic(RulesOverview next, Future<void> Function() call) async {
    final previous = _current;
    state = AsyncData(next);
    try {
      await call();
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }

  Future<void> setAutonomy(AutonomyLevel level) async {
    final current = _current;
    if (current == null || current.autonomy == level) return;
    await _optimistic(current.copyWith(autonomy: level), () => _repo.setAutonomy(level));
  }

  Future<void> setActive(StoreRule rule, bool active) async {
    final current = _current;
    if (current == null) return;
    await _optimistic(
      current.copyWith(rules: [for (final r in current.rules) r.id == rule.id ? r.copyWith(active: active) : r]),
      () async {
        final saved = await _repo.setActive(rule.id, active);
        final now = _current;
        if (now != null) state = AsyncData(now.copyWith(rules: [for (final r in now.rules) r.id == saved.id ? saved : r]));
      },
    );
  }

  Future<void> add(RuleType type, Json params) async {
    final created = await _repo.create(type, params);
    final current = _current;
    if (current != null) state = AsyncData(current.copyWith(rules: [...current.rules, created]));
  }

  /// Ganti isi aturan (angka, jam, pilihan). Kalimatnya disusun ulang server.
  Future<void> edit(StoreRule rule, Json params) async {
    final saved = await _repo.updateParams(rule.id, params);
    final current = _current;
    if (current != null) state = AsyncData(current.copyWith(rules: [for (final r in current.rules) r.id == saved.id ? saved : r]));
  }

  Future<void> remove(StoreRule rule) async {
    final current = _current;
    if (current == null) return;
    await _optimistic(current.copyWith(rules: [for (final r in current.rules) if (r.id != rule.id) r]), () => _repo.remove(rule.id));
  }
}

final storeRulesProvider = AsyncNotifierProvider<StoreRulesController, RulesOverview>(StoreRulesController.new);
