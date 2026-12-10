import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/alerts_repository.dart';
import '../data/chat_models.dart';

/// Peringatan proaktif yang tampil sebagai sapaan agen di atas chat (Alur 5).
/// Dimuat saat aplikasi dibuka, ditambah lewat event SSE `alert.created`.
class AlertsController extends AsyncNotifier<List<ProactiveAlertItem>> {
  AlertsRepository get _repo => ref.read(alertsRepositoryProvider);

  @override
  Future<List<ProactiveAlertItem>> build() async {
    if (ref.watch(currentUserProvider) == null) return const [];
    return _repo.list();
  }

  /// Peringatan baru dari SSE (payload sama dengan item `GET /alerts`).
  void addFromEvent(ProactiveAlertItem alert) {
    final current = state.value ?? const [];
    if (alert.id != null && current.any((a) => a.id == alert.id)) return;
    state = AsyncData([alert, ...current]);
  }

  void _remove(bool Function(ProactiveAlertItem a) test) {
    final current = state.value;
    if (current != null) state = AsyncData([for (final a in current) if (!test(a)) a]);
  }

  /// Penjual mengetuk aksi: peringatan dianggap sudah ditindaklanjuti.
  Future<void> markActed(ProactiveAlertItem alert) async {
    final id = alert.id;
    _remove((a) => identical(a, alert) || (id != null && a.id == id));
    if (id != null) await _repo.dismiss(id, acted: true);
  }

  /// Bisukan jenis ini 24 jam: semua peringatan jenis itu disembunyikan.
  Future<void> mute(ProactiveAlertItem alert) async {
    final previous = state.value;
    _remove((a) => a.kind == alert.kind);
    try {
      await _repo.mute(alert.kind);
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }
}

final alertsProvider = AsyncNotifierProvider<AlertsController, List<ProactiveAlertItem>>(AlertsController.new);
