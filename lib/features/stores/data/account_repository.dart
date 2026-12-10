import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import '../../auth/application/session_controller.dart';
import '../../chat/application/slash_suggestions.dart';
import '../../chat/data/card_mapper.dart';
import '../../chat/data/chat_models.dart';

/// Mode koneksi toko (AGENTS.md §2.4).
enum StoreMode {
  simulated,
  imported,
  live;

  static StoreMode fromApi(String? v) => switch (v) {
        'IMPORTED' => imported,
        'LIVE' => live,
        _ => simulated,
      };
}

class ConnectedStore {
  const ConnectedStore({
    required this.id,
    required this.name,
    required this.marketplace,
    required this.mode,
    required this.lastImportedAt,
    required this.productCount,
    required this.orderCount,
  });

  final String id;
  final String name;
  final Marketplace marketplace;
  final StoreMode mode;
  final DateTime? lastImportedAt;
  final int productCount;
  final int orderCount;
}

class StoresOverview {
  const StoresOverview({required this.stores, required this.catalog});

  final List<ConnectedStore> stores;

  /// Untuk autocomplete `/ikatera@…` (pencocokan tetap di backend).
  final SlashCatalog catalog;

  static StoresOverview fromJson(Json json) {
    final stores = [
      for (final s in asJsonList(json['stores']))
        if (Marketplace.tryFromApi(s['marketplace']) case final mp?)
          ConnectedStore(
            id: readString(s, 'id') ?? '',
            name: readString(s, 'name') ?? '',
            marketplace: mp,
            mode: StoreMode.fromApi(readString(s, 'mode')),
            lastImportedAt: readDate(s, 'lastImportedAt'),
            productCount: readInt(s, 'productCount') ?? 0,
            orderCount: readInt(s, 'orderCount') ?? 0,
          ),
    ];
    final byMarketplace = <Marketplace, List<String>>{};
    for (final s in stores) {
      byMarketplace.putIfAbsent(s.marketplace, () => []).add(s.name);
    }
    return StoresOverview(
      stores: stores,
      catalog: SlashCatalog(
        stores: byMarketplace,
        products: [for (final p in asJsonList(json['products'])) ?readString(p, 'name')],
      ),
    );
  }
}

class AgentQuota {
  const AgentQuota({required this.used, required this.limit, required this.remaining});

  final int used;
  final int limit;
  final int remaining;
}

class AccountRepository {
  const AccountRepository(this._api);

  final ApiClient _api;

  Future<AgentQuota> quota() => _api.get('/me', parse: (data) {
        final q = asJson(asJson(data)['agentQuota']);
        return AgentQuota(used: readInt(q, 'used') ?? 0, limit: readInt(q, 'limit') ?? 0, remaining: readInt(q, 'remaining') ?? 0);
      });

  Future<StoresOverview> stores() => _api.get('/stores', parse: (data) => StoresOverview.fromJson(asJson(data)));

  /// Ringkasan omzet = kartu `sales_summary` (angka dari backend).
  Future<AgentCard?> dashboard({Marketplace? marketplace}) => _api.get(
        '/dashboard/summary',
        query: {'marketplace': ?marketplace?.apiValue},
        parse: (data) => mapCard('sales_summary', data),
      );
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) => AccountRepository(ref.watch(apiClientProvider)));

/// Sisa kuota agen hari ini (drawer). Di-refresh tiap drawer dibuka.
final agentQuotaProvider = FutureProvider.autoDispose<AgentQuota?>((ref) async {
  if (ref.watch(currentUserProvider) == null) return null;
  return ref.watch(accountRepositoryProvider).quota();
});

final storesProvider = FutureProvider<StoresOverview?>((ref) async {
  if (ref.watch(currentUserProvider) == null) return null;
  return ref.watch(accountRepositoryProvider).stores();
});

final dashboardProvider = FutureProvider.autoDispose.family<AgentCard?, Marketplace?>((ref, marketplace) async {
  if (ref.watch(currentUserProvider) == null) return null;
  return ref.watch(accountRepositoryProvider).dashboard(marketplace: marketplace);
});
