import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';

/// Filter riwayat (`GET /activity?filter=`).
enum ActivityFilter {
  actions('actions', 'Semua aksi'),
  auto('auto', 'Otomatis'),
  approved('approved', 'Kamu setujui'),
  rejected('rejected', 'Kamu tolak'),
  blocked('blocked', 'Ditolak aturan');

  const ActivityFilter(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Bagaimana aksi diputuskan (AuditLog.decision).
enum ActivityDecision {
  approvedBySeller,
  rejectedBySeller,
  autoByRule,
  blockedByRule,
  notRequired,
  none;

  static ActivityDecision fromApi(Object? value) => switch (value) {
        'APPROVED_BY_SELLER' => approvedBySeller,
        'REJECTED_BY_SELLER' => rejectedBySeller,
        'AUTO_BY_RULE' => autoByRule,
        'BLOCKED_BY_RULE' => blockedByRule,
        'NOT_REQUIRED' => notRequired,
        _ => none,
      };
}

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.byAgent,
    required this.decision,
    required this.summary,
    required this.marketplaces,
    required this.createdAt,
    this.canUndo = false,
  });

  factory ActivityItem.fromJson(Json json) => ActivityItem(
        id: readString(json, 'id') ?? '',
        byAgent: readString(json, 'actor') == 'AGENT',
        decision: ActivityDecision.fromApi(json['decision']),
        summary: readString(json, 'summary') ?? '',
        marketplaces: [for (final m in readStrings(json, 'affectedMarketplaces')) ?Marketplace.tryFromApi(m)],
        createdAt: readDate(json, 'createdAt') ?? DateTime.now(),
        canUndo: readBool(json, 'canUndo'),
      );

  final String id;
  final bool byAgent;
  final ActivityDecision decision;
  final String summary;
  final List<Marketplace> marketplaces;
  final DateTime createdAt;

  /// Aksi otomatis yang masih bisa dibatalkan (maks. 24 jam).
  final bool canUndo;
}

class ActivityPage {
  const ActivityPage({required this.items, required this.nextCursor});

  final List<ActivityItem> items;

  /// null = tidak ada halaman berikutnya.
  final String? nextCursor;
}

class ActivityRepository {
  const ActivityRepository(this._api);

  final ApiClient _api;

  Future<ActivityPage> list({ActivityFilter filter = ActivityFilter.actions, String? before, int limit = 30}) => _api.get(
        '/activity',
        query: {'filter': filter.apiValue, 'limit': '$limit', 'before': ?before},
        parse: (data) {
          final json = asJson(data);
          return ActivityPage(
            items: [for (final item in asJsonList(json['items'])) ActivityItem.fromJson(item)],
            nextCursor: readString(json, 'nextCursor'),
          );
        },
      );
}

final activityRepositoryProvider = Provider<ActivityRepository>((ref) => ActivityRepository(ref.watch(apiClientProvider)));
