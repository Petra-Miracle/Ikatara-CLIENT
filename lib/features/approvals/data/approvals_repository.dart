import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_client.dart';
import '../../../core/risk_level.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/json.dart';
import '../../chat/data/chat_models.dart';

/// Teks dampak untuk kartu persetujuan, disusun dari `impact` backend.
/// Hanya memformat angka yang sudah dihitung server (stok lama → baru,
/// harga, persen); tidak ada perhitungan di aplikasi.
String approvalImpactText(String toolName, Json impact) {
  final store = readString(impact, 'storeName');
  final at = store == null ? '' : ' di $store';
  switch (toolName) {
    case 'accept_order':
      final lines = <String>[
        [
          readString(impact, 'orderExternalId'),
          if (readInt(impact, 'totalAmount') case final total?) formatRupiah(total),
        ].whereType<String>().join(' · '),
        // Produk sudah ada di judul; cukup stok akhirnya bila ada penyamaan stok.
        if (asJsonList(impact['stockChanges']).isEmpty)
          for (final item in asJsonList(impact['items']))
            [
              '${readInt(item, 'quantity') ?? 1}× ${readString(item, 'productName') ?? 'Produk'}',
              if (readInt(item, 'recordedStock') case final stock?) 'stok $stock',
            ].join(' · '),
        ..._stockChangeLines(impact),
      ];
      return lines.where((l) => l.isNotEmpty).join('\n');
    case 'reject_or_cancel_order':
      return [
        readString(impact, 'consequence'),
        [
          readString(impact, 'orderExternalId'),
          if (readInt(impact, 'totalAmount') case final total?) formatRupiah(total),
        ].whereType<String>().join(' · '),
        ..._stockChangeLines(impact),
      ].whereType<String>().where((l) => l.isNotEmpty).join('\n');
    case 'update_stock':
      final from = readInt(impact, 'from');
      final to = readInt(impact, 'to');
      if (from == null || to == null) return '';
      return 'Stok ${readString(impact, 'title') ?? 'produk'}$at: $from → $to';
    case 'update_price':
      final from = readInt(impact, 'from');
      final to = readInt(impact, 'to');
      if (from == null || to == null) return '';
      final pct = formatPercentChange(readDouble(impact, 'changePct'));
      return 'Harga ${readString(impact, 'title') ?? 'produk'}$at: ${formatRupiah(from)} → ${formatRupiah(to)}'
          '${pct == null ? '' : ' ($pct)'}';
    case 'set_preorder_mode':
      String stores(String key) => [
            for (final s in asJsonList(impact[key]))
              '${readString(s, 'storeName') ?? 'Toko'} (${Marketplace.tryFromApi(s['marketplace'])?.label ?? '-'})',
          ].join(', ');
      final manual = stores('manualStores');
      return [
        readString(impact, 'consequence'),
        if (stores('listings') case final s when s.isNotEmpty) 'Diubah di: $s',
        if (manual.isNotEmpty) 'Ubah manual (data impor): $manual',
      ].whereType<String>().where((l) => l.isNotEmpty).join('\n');
    case 'propose_store_rule':
      return [
        readString(impact, 'description'),
        if (readString(impact, 'reason') case final r?) 'Alasan: $r',
        readString(impact, 'consequence'),
      ].whereType<String>().where((l) => l.isNotEmpty).join('\n');
    case 'publish_listing':
      String stores(String key) => [
            for (final s in asJsonList(impact[key]))
              '${readString(s, 'storeName') ?? 'Toko'} (${Marketplace.tryFromApi(s['marketplace'])?.label ?? '-'})',
          ].join(', ');
      final price = readInt(impact, 'price');
      final manual = stores('manualStores');
      return [
        readString(impact, 'consequence'),
        [
          if (price != null) 'Harga ${formatRupiah(price)}',
          if (readInt(impact, 'stock') case final stock?) 'stok $stock',
        ].join(' · '),
        if (stores('stores') case final s when s.isNotEmpty) 'Dipasang di: $s',
        if (manual.isNotEmpty) 'Pasang manual (data impor): $manual',
        if (readBool(impact, 'aiGenerated')) 'Deskripsi berlabel "Dibuat dengan bantuan AI".',
      ].whereType<String>().where((l) => l.isNotEmpty).join('\n');
  }
  return '';
}

/// `impact.stockChanges[]`: penyamaan stok di semua toko setelah disetujui.
/// Satu baris per produk ("Stok jadi 1 di 3 toko"); toko impor disebut terpisah
/// karena harus diubah sendiri.
List<String> _stockChangeLines(Json impact) {
  final changes = asJsonList(impact['stockChanges']);
  final groups = <(String, int?), int>{};
  final manual = <String>[];
  for (final c in changes) {
    if (readBool(c, 'manual')) {
      manual.add('${readString(c, 'storeName') ?? 'Toko impor'} jadi ${readInt(c, 'to') ?? '?'}');
      continue;
    }
    groups.update((readString(c, 'title') ?? 'produk', readInt(c, 'to')), (n) => n + 1, ifAbsent: () => 1);
  }
  final oneProduct = groups.keys.map((k) => k.$1).toSet().length <= 1;
  return [
    for (final MapEntry(key: (title, to), value: stores) in groups.entries)
      '${oneProduct ? 'Stok' : 'Stok $title'} jadi ${to ?? '?'} di $stores toko',
    if (manual.isNotEmpty) 'Ubah sendiri (data impor): ${manual.join(', ')}',
  ];
}

ApprovalState approvalStateFromApi(String? status, DateTime? expiresAt, {DateTime? now}) => switch (status) {
      'APPROVED' => ApprovalState.approved,
      'REJECTED' => ApprovalState.rejected,
      'EXPIRED' => ApprovalState.expired,
      _ when expiresAt != null && !expiresAt.isAfter(now ?? DateTime.now()) => ApprovalState.expired,
      _ => ApprovalState.pending,
    };

/// Kartu persetujuan dari `cardPayload` (chat) atau item `GET /approvals`.
/// `idKey` beda: `approvalId` di kartu chat, `id` di antrean.
ApprovalCardData approvalCardFromJson(Json json, {required String idKey, DateTime? now}) {
  final toolName = readString(json, 'toolName') ?? '';
  final expiresAt = readDate(json, 'expiresAt');
  return ApprovalCardData(
    id: readString(json, idKey) ?? '',
    riskLevel: RiskLevel.tryFromApi(json['riskLevel']),
    title: readString(json, 'summary') ?? 'Usulan aksi',
    impact: approvalImpactText(toolName, asJson(json['impact'])),
    affectedMarketplaces: [
      for (final m in readStrings(json, 'affectedMarketplaces')) ?Marketplace.tryFromApi(m),
    ],
    state: approvalStateFromApi(readString(json, 'status'), expiresAt, now: now),
    expiresAt: expiresAt,
    editable: [
      for (final f in asJsonList(json['editable']))
        if ((readString(f, 'key'), readInt(f, 'value'), readInt(f, 'min'), readInt(f, 'max'))
            case (final key?, final value?, final min?, final max?))
          EditableField(
            key: key,
            label: readString(f, 'label') ?? 'Jumlah',
            value: value,
            min: min,
            max: max,
            isRupiah: readString(f, 'unit') == 'rupiah',
          ),
    ],
  );
}

/// Hasil `POST /approvals/:id/approve`.
class ApprovalOutcome {
  const ApprovalOutcome({required this.ok, required this.summary});

  /// false = sudah disetujui tetapi aksinya gagal (mis. pesanan keburu dibatalkan).
  final bool ok;
  final String summary;
}

/// Kunci idempotensi acak (32 heksadesimal), dibuat sekali per persetujuan.
String newIdempotencyKey([Random? random]) {
  final r = random ?? Random.secure();
  return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
}

class ApprovalsRepository {
  const ApprovalsRepository(this._api);

  final ApiClient _api;

  Future<List<ApprovalCardData>> pending() => _api.get(
        '/approvals',
        query: {'status': 'PENDING'},
        parse: (data) => [
          for (final item in data is List ? data : const [])
            if (item is Map) approvalCardFromJson(asJson(item), idKey: 'id'),
        ],
      );

  /// [confirmed] wajib true untuk risiko HIGH (setelah dialog konfirmasi kedua).
  Future<ApprovalOutcome> approve(String id, {required String idempotencyKey, required bool confirmed}) => _api.post(
        '/approvals/$id/approve',
        body: {'idempotencyKey': idempotencyKey, 'confirmed': confirmed},
        parse: (data) {
          final execution = asJson(asJson(data)['execution']);
          return ApprovalOutcome(
            ok: readBool(execution, 'ok'),
            summary: readString(execution, 'summary') ?? 'Aksi sudah diproses.',
          );
        },
      );

  /// Ganti angka usulan. Server menghitung ulang dampak dan mengecek aturan toko.
  Future<ApprovalCardData> edit(String id, Map<String, int> values) => _api.patch(
        '/approvals/$id',
        body: values,
        parse: (data) => approvalCardFromJson(asJson(data), idKey: 'id'),
      );

  Future<void> reject(String id) => _api.post('/approvals/$id/reject', body: const <String, dynamic>{}, parse: (_) {});
}

final approvalsRepositoryProvider = Provider<ApprovalsRepository>((ref) => ApprovalsRepository(ref.watch(apiClientProvider)));
