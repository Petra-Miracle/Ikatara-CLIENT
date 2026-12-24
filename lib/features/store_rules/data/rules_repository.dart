import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';

/// Tingkat otonomi (AGENTS.md Alur 7). Aksi berisiko tinggi selalu minta
/// persetujuan + konfirmasi ganda di semua tingkat.
enum AutonomyLevel {
  alwaysAsk('ALWAYS_ASK', 'Selalu tanya', 'Semua aksi tunggu izinmu'),
  balanced('BALANCED', 'Seimbang', 'Otomatis hanya yang diizinkan aturan'),
  fullTrust('FULL_TRUST', 'Percaya penuh', 'Otomatis selama tidak melanggar aturan');

  const AutonomyLevel(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;

  static AutonomyLevel fromApi(Object? value) =>
      values.firstWhere((l) => l.apiValue == value, orElse: () => AutonomyLevel.alwaysAsk);
}

/// Template aturan (bukan teks bebas).
enum RuleType {
  minPrice('MIN_PRICE', 'Harga minimum', 'Harga di bawah ini ditolak.'),
  maxPriceChangePct('MAX_PRICE_CHANGE_PCT', 'Batas perubahan harga', 'Batas sekali ubah harga.'),
  autoAcceptOrderMaxQty('AUTO_ACCEPT_ORDER_MAX_QTY', 'Terima pesanan kecil', 'Otomatis setelah kamu jawab stok ada.'),
  quietHours('QUIET_HOURS', 'Jam tenang', 'Tanpa pengingat di jam ini.'),
  neverAuto('NEVER_AUTO', 'Aksi yang selalu ditanya', 'Aksi ini tidak pernah otomatis.');

  const RuleType(this.apiValue, this.label, this.hint);

  final String apiValue;
  final String label;
  final String hint;

  static RuleType? tryFromApi(Object? value) {
    for (final t in values) {
      if (t.apiValue == value) return t;
    }
    return null;
  }
}

/// Aksi yang bisa dipilih untuk "Selalu tanya untuk aksi tertentu".
const neverAutoTools = {
  'accept_order': 'Terima pesanan',
  'update_stock': 'Ubah stok',
  'set_preorder_mode': 'Pre-order',
};

class StoreRule {
  const StoreRule({
    required this.id,
    required this.type,
    required this.params,
    required this.active,
    required this.proposedByAgent,
    required this.approved,
    required this.description,
  });

  final String id;
  final RuleType type;
  final Json params;
  final bool active;
  final bool proposedByAgent;

  /// false = usulan agen yang belum kamu setujui (aktifkan untuk menyetujui).
  final bool approved;

  /// Teks dari server, mis. "Harga tenun minimal Rp200.000".
  final String description;

  /// Hanya aturan aktif + disetujui yang dipatuhi agen.
  bool get inEffect => active && approved;

  static StoreRule? fromJson(Json json) {
    final id = readString(json, 'id');
    final type = RuleType.tryFromApi(json['type']);
    if (id == null || type == null) return null;
    return StoreRule(
      id: id,
      type: type,
      params: asJson(json['params']),
      active: readBool(json, 'active'),
      proposedByAgent: readBool(json, 'proposedByAgent'),
      approved: readDate(json, 'approvedAt') != null,
      description: readString(json, 'description') ?? type.label,
    );
  }

  StoreRule copyWith({bool? active}) => StoreRule(
        id: id,
        type: type,
        params: params,
        active: active ?? this.active,
        proposedByAgent: proposedByAgent,
        approved: approved || (active ?? false),
        description: description,
      );
}

class RulesOverview {
  const RulesOverview({required this.autonomy, required this.rules});

  final AutonomyLevel autonomy;
  final List<StoreRule> rules;

  factory RulesOverview.fromJson(Json json) => RulesOverview(
        autonomy: AutonomyLevel.fromApi(json['autonomy']),
        rules: [for (final r in asJsonList(json['rules'])) ?StoreRule.fromJson(r)],
      );

  RulesOverview copyWith({AutonomyLevel? autonomy, List<StoreRule>? rules}) =>
      RulesOverview(autonomy: autonomy ?? this.autonomy, rules: rules ?? this.rules);
}

/// `GET/POST/PATCH/DELETE /rules`, `PUT /autonomy` (docs/api.md "Aturan toko").
class RulesRepository {
  RulesRepository(this._api);

  final ApiClient _api;

  Future<RulesOverview> overview() => _api.get('/rules', parse: (d) => RulesOverview.fromJson(asJson(d)));

  Future<StoreRule> create(RuleType type, Json params, {bool active = true}) => _api.post(
        '/rules',
        body: {'type': type.apiValue, 'params': params, 'active': active},
        parse: (d) => StoreRule.fromJson(asJson(d)) ?? (throw const FormatException('aturan')),
      );

  Future<StoreRule> setActive(String id, bool active) => _api.patch(
        '/rules/${Uri.encodeComponent(id)}',
        body: {'active': active},
        parse: (d) => StoreRule.fromJson(asJson(d)) ?? (throw const FormatException('aturan')),
      );

  Future<StoreRule> updateParams(String id, Json params) => _api.patch(
        '/rules/${Uri.encodeComponent(id)}',
        body: {'params': params},
        parse: (d) => StoreRule.fromJson(asJson(d)) ?? (throw const FormatException('aturan')),
      );

  Future<void> remove(String id) => _api.delete('/rules/${Uri.encodeComponent(id)}', parse: (_) {});

  Future<AutonomyLevel> setAutonomy(AutonomyLevel level) => _api.put(
        '/autonomy',
        body: {'level': level.apiValue},
        parse: (d) => AutonomyLevel.fromApi(asJson(d)['autonomy']),
      );
}

final rulesRepositoryProvider = Provider<RulesRepository>((ref) => RulesRepository(ref.watch(apiClientProvider)));
