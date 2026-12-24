import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import 'chat_models.dart';

/// Peringatan proaktif (Alur 5). Pemicu & judul dihitung backend (services/monitor.ts).
class AlertsRepository {
  AlertsRepository(this._api);

  final ApiClient _api;

  Future<List<ProactiveAlertItem>> list() => _api.get(
        '/alerts',
        parse: (d) => [for (final a in asJsonList(asJson(d)['alerts'])) ?ProactiveAlertItem.fromJson(a)],
      );

  /// [acted] = penjual mengetuk tombol aksi (bukan sekadar menutup).
  Future<void> dismiss(String id, {bool acted = false}) => _api.post(
        '/alerts/${Uri.encodeComponent(id)}/dismiss',
        body: {'status': acted ? 'ACTED' : 'DISMISSED'},
        parse: (_) {},
      );

  /// Menu "Bisukan 24 jam"; [forever] = dimatikan dari Pengaturan.
  Future<void> mute(ProactiveAlertKind kind, {bool forever = false}) =>
      _api.post('/alerts/mute', body: {'type': kind.apiValue, 'duration': forever ? 'forever' : '1d'}, parse: (_) {});

  Future<void> unmute(ProactiveAlertKind kind) => _api.delete('/alerts/mute/${kind.apiValue}', parse: (_) {});

  /// Jenis yang sedang dibisukan.
  Future<Set<ProactiveAlertKind>> mutes() => _api.get(
        '/alerts',
        parse: (d) => {for (final m in asJsonList(asJson(d)['mutes'])) ?ProactiveAlertKind.tryFromApi(m['type'])},
      );
}

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) => AlertsRepository(ref.watch(apiClientProvider)));
