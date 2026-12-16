import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';

/// Status draf di backend.
enum ListingDraftStatus {
  draft,
  published,
  discarded;

  static ListingDraftStatus fromApi(String? value) => switch (value) {
        'PUBLISHED' => published,
        'DISCARDED' => discarded,
        _ => draft,
      };
}

/// Draf produk baru (Alur 3). Saran harga dari data (backend), bukan dari AI.
class ListingDraft {
  const ListingDraft({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priceMin,
    required this.priceMax,
    required this.price,
    required this.initialStock,
    required this.targetMarketplaces,
    required this.aiGenerated,
    required this.status,
    required this.trendKeyword,
    required this.trendSource,
    required this.trendCheckedAt,
    required this.isSimulated,
  });

  factory ListingDraft.fromJson(Json json) {
    final trend = asJson(json['trend']);
    return ListingDraft(
      id: readString(json, 'id') ?? readString(json, 'draftId') ?? '',
      title: readString(json, 'title') ?? '',
      description: readString(json, 'description') ?? '',
      category: readString(json, 'category') ?? '',
      priceMin: readInt(json, 'priceMin'),
      priceMax: readInt(json, 'priceMax'),
      price: readInt(json, 'price'),
      initialStock: readInt(json, 'initialStock'),
      targetMarketplaces: [for (final m in readStrings(json, 'targetMarketplaces')) ?Marketplace.tryFromApi(m)],
      aiGenerated: readBool(json, 'aiGenerated', fallback: true),
      status: ListingDraftStatus.fromApi(readString(json, 'status')),
      trendKeyword: readString(trend, 'keyword'),
      trendSource: readString(trend, 'sourceLabel'),
      trendCheckedAt: readDate(trend, 'checkedAt'),
      isSimulated: readBool(json, 'isSimulated'),
    );
  }

  final String id;
  final String title;
  final String description;
  final String category;
  final int? priceMin;
  final int? priceMax;
  final int? price;
  final int? initialStock;
  final List<Marketplace> targetMarketplaces;
  final bool aiGenerated;
  final ListingDraftStatus status;
  final String? trendKeyword;
  final String? trendSource;
  final DateTime? trendCheckedAt;
  final bool isSimulated;

  bool get editable => status == ListingDraftStatus.draft;
}

/// Perubahan dari penjual (`PATCH /listing-drafts/:id`).
class ListingDraftPatch {
  const ListingDraftPatch({
    required this.title,
    required this.description,
    required this.price,
    required this.initialStock,
    required this.targetMarketplaces,
  });

  final String title;
  final String description;
  final int? price;
  final int? initialStock;
  final List<Marketplace> targetMarketplaces;

  Json toJson() => {
        'title': title,
        'description': description,
        'price': price,
        'initialStock': initialStock,
        'targetMarketplaces': [for (final m in targetMarketplaces) m.apiValue],
      };
}

class ListingDraftsRepository {
  const ListingDraftsRepository(this._api);

  final ApiClient _api;

  /// Draf yang belum dipasang, terbaru dulu.
  Future<List<ListingDraft>> list() => _api.get(
        '/listing-drafts',
        parse: (data) => [for (final d in asJsonList(data)) ListingDraft.fromJson(d)],
      );

  Future<ListingDraft> get(String id) => _api.get(
        '/listing-drafts/${Uri.encodeComponent(id)}',
        parse: (data) => ListingDraft.fromJson(asJson(data)),
      );

  Future<ListingDraft> update(String id, ListingDraftPatch patch) => _api.patch(
        '/listing-drafts/${Uri.encodeComponent(id)}',
        body: patch.toJson(),
        parse: (data) => ListingDraft.fromJson(asJson(data)),
      );

  Future<ListingDraft> discard(String id) => _api.delete(
        '/listing-drafts/${Uri.encodeComponent(id)}',
        parse: (data) => ListingDraft.fromJson(asJson(data)),
      );
}

/// Daftar draf untuk layar "Draf produk".
final listingDraftsProvider = FutureProvider.autoDispose<List<ListingDraft>>(
  (ref) => ref.watch(listingDraftsRepositoryProvider).list(),
);

final listingDraftsRepositoryProvider =
    Provider<ListingDraftsRepository>((ref) => ListingDraftsRepository(ref.watch(apiClientProvider)));
