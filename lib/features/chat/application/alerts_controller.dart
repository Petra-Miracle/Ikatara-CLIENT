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
    _twins.clear();
    return _dedupe(await _repo.list());
  }

  /// Id peringatan kembar yang disembunyikan, per [ProactiveAlertItem.sameAsKey].
  /// Ikut ditutup di server supaya tidak muncul lagi saat dimuat ulang.
  final _twins = <String, Set<String>>{};

  List<ProactiveAlertItem> _dedupe(List<ProactiveAlertItem> alerts) {
    final kept = dedupeAlerts(alerts);
    for (final a in alerts) {
      final id = a.id;
      if (id != null && !kept.any((k) => k.id == id)) (_twins[a.sameAsKey] ??= {}).add(id);
    }
    return kept;
  }

  /// Peringatan baru dari SSE (payload sama dengan item `GET /alerts`).
  void addFromEvent(ProactiveAlertItem alert) {
    final current = state.value ?? const [];
    if (alert.id != null && current.any((a) => a.id == alert.id)) return;
    state = AsyncData(_dedupe([alert, ...current]));
  }

  void _remove(bool Function(ProactiveAlertItem a) test) {
    final current = state.value;
    if (current != null) state = AsyncData([for (final a in current) if (!test(a)) a]);
  }

  /// Penjual mengetuk aksi: peringatan dianggap sudah ditindaklanjuti.
  Future<void> markActed(ProactiveAlertItem alert) async {
    final id = alert.id;
    _remove((a) => identical(a, alert) || (id != null && a.id == id));
    final ids = {?id, ...?_twins.remove(alert.sameAsKey)};
    for (final i in ids) {
      await _repo.dismiss(i, acted: true);
    }
  }

  /// Bisukan jenis ini 24 jam: semua peringatan jenis itu disembunyikan.
  Future<void> mute(ProactiveAlertItem alert) async {
    final previous = state.value;
    _remove((a) => a.kind == alert.kind);
    try {
      await _repo.mute(alert.kind);
      ref.invalidate(mutedAlertsProvider);
    } catch (_) {
      if (previous != null) state = AsyncData(previous);
      rethrow;
    }
  }
}

/// Buang peringatan kembar (jenis + judul sama), pertahankan yang pertama (terbaru).
List<ProactiveAlertItem> dedupeAlerts(List<ProactiveAlertItem> alerts) {
  final seen = <String>{};
  return [for (final a in alerts) if (seen.add(a.sameAsKey)) a];
}

/// Jenis peringatan yang dimatikan (Pengaturan → Peringatan).
class MutedAlertsController extends AsyncNotifier<Set<ProactiveAlertKind>> {
  @override
  Future<Set<ProactiveAlertKind>> build() async {
    if (ref.watch(currentUserProvider) == null) return const {};
    return ref.read(alertsRepositoryProvider).mutes();
  }

  /// Langsung tampil, dikembalikan bila server menolak (error dilempar).
  Future<void> setEnabled(ProactiveAlertKind kind, bool enabled) async {
    final previous = state.value;
    if (previous == null) return;
    state = AsyncData(enabled ? previous.difference({kind}) : {...previous, kind});
    final repo = ref.read(alertsRepositoryProvider);
    try {
      await (enabled ? repo.unmute(kind) : repo.mute(kind, forever: true));
      ref.invalidate(alertsProvider);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final mutedAlertsProvider =
    AsyncNotifierProvider<MutedAlertsController, Set<ProactiveAlertKind>>(MutedAlertsController.new);

final alertsProvider = AsyncNotifierProvider<AlertsController, List<ProactiveAlertItem>>(AlertsController.new);
