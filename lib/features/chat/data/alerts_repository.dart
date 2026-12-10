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

  /// Menu "Bisukan 24 jam".
  Future<void> mute(ProactiveAlertKind kind) =>
      _api.post('/alerts/mute', body: {'type': kind.apiValue, 'duration': '1d'}, parse: (_) {});
}

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) => AlertsRepository(ref.watch(apiClientProvider)));
