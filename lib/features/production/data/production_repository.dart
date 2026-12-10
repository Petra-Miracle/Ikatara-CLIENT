import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';

/// Status rencana produksi (sama dengan `ProductionPlanStatus` di backend).
enum PlanStatus {
  notStarted('NOT_STARTED', 'Belum mulai'),
  inProgress('IN_PROGRESS', 'Sedang dibuat'),
  done('DONE', 'Selesai'),
  cancelled('CANCELLED', 'Dibatalkan');

  const PlanStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PlanStatus fromApi(Object? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => PlanStatus.notStarted);
}

/// Rencana produksi (Alur 6). Angka & tanggal dari backend (services/forecast.ts).
class ProductionPlan {
  const ProductionPlan({
    required this.id,
    required this.productName,
    required this.quantity,
    required this.startBy,
    required this.readyAt,
    required this.status,
    this.late = false,
    this.basis,
  });

  final String id;
  final String productName;
  final int quantity;
  final DateTime startBy;
  final DateTime readyAt;
  final PlanStatus status;

  /// Belum dimulai padahal tanggal mulai sudah lewat.
  final bool late;

  /// Dasar hitungan perkiraan, mis. "berdasarkan rata-rata 14 hari terakhir (...)".
  final String? basis;

  ProductionPlan copyWith({PlanStatus? status}) => ProductionPlan(
        id: id,
        productName: productName,
        quantity: quantity,
        startBy: startBy,
        readyAt: readyAt,
        status: status ?? this.status,
        late: status == null ? late : (late && status == PlanStatus.notStarted),
        basis: basis,
      );

  static ProductionPlan? fromJson(Json json) {
    final id = readString(json, 'id');
    final startBy = readDate(json, 'startBy');
    final readyAt = readDate(json, 'estimatedReadyAt');
    if (id == null || startBy == null || readyAt == null) return null;
    return ProductionPlan(
      id: id,
      productName: readString(json, 'productName') ?? 'Produk',
      quantity: readInt(json, 'quantity') ?? 0,
      startBy: startBy,
      readyAt: readyAt,
      status: PlanStatus.fromApi(json['status']),
      late: readBool(json, 'late'),
      basis: readString(json, 'basis'),
    );
  }
}

class CreatedPlan {
  const CreatedPlan({required this.plan, required this.summary});

  final ProductionPlan plan;
  final String summary;
}

class ProductionRepository {
  ProductionRepository(this._api);

  final ApiClient _api;

  Future<List<ProductionPlan>> list() => _api.get(
        '/production-plans',
        parse: (d) => [for (final p in asJsonList(asJson(d)['plans'])) ?ProductionPlan.fromJson(p)],
      );

  /// Tanpa [quantity]: backend memakai saran produksi dari perkiraan.
  Future<CreatedPlan> create(String productId, {int? quantity}) => _api.post(
        '/production-plans',
        body: {'productId': productId, 'quantity': ?quantity},
        parse: (d) {
          final json = asJson(d);
          final plan = ProductionPlan.fromJson(asJson(json['plan'])) ?? (throw const FormatException('rencana'));
          return CreatedPlan(plan: plan, summary: readString(json, 'summary') ?? 'Rencana produksi disimpan.');
        },
      );

  Future<ProductionPlan> setStatus(String id, PlanStatus status) => _api.patch(
        '/production-plans/${Uri.encodeComponent(id)}',
        body: {'status': status.apiValue},
        parse: (d) => ProductionPlan.fromJson(asJson(d)) ?? (throw const FormatException('rencana')),
      );
}

final productionRepositoryProvider =
    Provider<ProductionRepository>((ref) => ProductionRepository(ref.watch(apiClientProvider)));
