import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:ikatara/app/theme_mode.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/core/utils/json.dart';
import 'package:ikatara/features/activity_log/data/activity_repository.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/stores/data/account_repository.dart';
import 'package:ikatara/features/auth/data/auth_repository.dart';
import 'package:ikatara/features/auth/data/facebook_auth.dart';
import 'package:ikatara/features/auth/data/google_auth.dart';
import 'package:ikatara/features/auth/data/session.dart';
import 'package:ikatara/features/chat/data/alerts_repository.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/chat/data/speech_input.dart';
import 'package:ikatara/features/imports/data/imports_repository.dart';
import 'package:ikatara/features/listing_drafts/data/listing_drafts_repository.dart';
import 'package:ikatara/features/production/data/production_repository.dart';
import 'package:ikatara/features/store_rules/data/rules_repository.dart';

/// Repository palsu untuk widget test (tanpa jaringan).

final demoSession = Session(
  token: 'token-uji',
  expiresAt: DateTime.now().add(const Duration(days: 7)),
  user: const SessionUser(id: 'u1', name: 'Mama Ria', email: 'mama.ria@ikatera.test', isDemo: true),
);

class FakeChatRepository implements ChatRepository {
  final sent = <String>[];

  /// Jawaban berikutnya; bila berisi [ApiException], dilempar.
  final replies = <Object>[];

  final sendCalls = <({String text, Marketplace? marketplace, bool retry})>[];

  @override
  Future<ChatReply> send(String text, {String? conversationId, Marketplace? marketplace, bool retry = false}) async {
    sent.add(text);
    sendCalls.add((text: text, marketplace: marketplace, retry: retry));
    final next = replies.isEmpty ? reply([agentText('Oke.')]) : replies.removeAt(0);
    if (next is ApiException) throw next;
    return next as ChatReply;
  }

  final stockAnswers = <({String orderId, StockAnswer answer, int? available, String? conversationId})>[];

  @override
  Future<ChatReply> answerStock(String orderId, StockAnswer answer, {int? available, String? conversationId}) async {
    stockAnswers.add((orderId: orderId, answer: answer, available: available, conversationId: conversationId));
    final next = replies.isEmpty ? reply([agentText('Oke.')]) : replies.removeAt(0);
    if (next is ApiException) throw next;
    return next as ChatReply;
  }

  final publishCalls = <({String draftId, List<Marketplace> marketplaces, String? conversationId})>[];

  @override
  Future<ChatReply> publishDraft(String draftId, List<Marketplace> marketplaces, {String? conversationId}) async {
    publishCalls.add((draftId: draftId, marketplaces: marketplaces, conversationId: conversationId));
    final next = replies.isEmpty ? reply([agentText('Oke.')]) : replies.removeAt(0);
    if (next is ApiException) throw next;
    return next as ChatReply;
  }

  final preorderCalls = <({String productId, bool enabled, String? conversationId})>[];

  @override
  Future<ChatReply> proposePreorder(String productId, {bool enabled = true, String? conversationId}) async {
    preorderCalls.add((productId: productId, enabled: enabled, conversationId: conversationId));
    final next = replies.isEmpty ? reply([agentText('Oke.')]) : replies.removeAt(0);
    if (next is ApiException) throw next;
    return next as ChatReply;
  }

  final undoCalls = <String>[];

  @override
  Future<ChatReply> undoAutoAction(String auditLogId, {String? conversationId}) async {
    undoCalls.add(auditLogId);
    final next = replies.isEmpty ? reply([agentText('Oke.')]) : replies.removeAt(0);
    if (next is ApiException) throw next;
    return next as ChatReply;
  }

  final feedbackCalls = <(String, MessageFeedback?)>[];
  ApiException? feedbackError;

  @override
  Future<void> setFeedback(String messageId, MessageFeedback? value) async {
    feedbackCalls.add((messageId, value));
    if (feedbackError case final e?) throw e;
  }

  /// Daftar percakapan untuk drawer (default kosong).
  List<ConversationSummary> conversationsValue = const [];
  List<ConversationSummary> get conversationList => conversationsValue;
  set conversationList(List<ConversationSummary> value) => conversationsValue = value;
  final openedConversations = <String>[];
  @override
  Future<List<ConversationSummary>> conversations() async => conversationsValue;

  @override
  Future<List<ApiMessage>> messages(String conversationId) async {
    openedConversations.add(conversationId);
    return const [];
  }
}

class FakeApprovalsRepository implements ApprovalsRepository {
  final approveCalls = <({String id, String key, bool confirmed})>[];
  final rejectCalls = <String>[];
  final approveErrors = <ApiException>[];
  List<ApprovalCardData> pendingValue = const [];

  List<ApprovalCardData> get pendingList => pendingValue;
  set pendingList(List<ApprovalCardData> value) => pendingValue = value;

  @override
  Future<List<ApprovalCardData>> pending() async => pendingValue;

  final editCalls = <(String, Map<String, int>)>[];

  /// Jawaban `PATCH /approvals/:id`; [ApiException] dilempar.
  Object? editResult;

  @override
  Future<ApprovalCardData> edit(String id, Map<String, int> values) async {
    editCalls.add((id, values));
    final result = editResult;
    if (result is ApiException) throw result;
    return result! as ApprovalCardData;
  }

  @override
  Future<ApprovalOutcome> approve(String id, {required String idempotencyKey, required bool confirmed}) async {
    approveCalls.add((id: id, key: idempotencyKey, confirmed: confirmed));
    if (approveErrors.isNotEmpty) throw approveErrors.removeAt(0);
    return const ApprovalOutcome(ok: true, summary: 'Pesanan SHP-00412 diterima.');
  }

  @override
  Future<void> reject(String id) async => rejectCalls.add(id);
}

class FakeDemoRepository implements DemoRepository {
  int resetCalls = 0;

  @override
  Future<Json> simulateOrder() async => orderCreatedPayload;

  @override
  Future<Json> resetDemo() async {
    resetCalls++;
    return const {'stores': 3, 'orders': 900};
  }
}

const orderCreatedPayload = <String, dynamic>{
  'order': {
    'id': 'ord-412',
    'marketplace': 'SHOPEE',
    'externalId': 'SHP-00412',
    'source': 'SIMULATED',
    'buyerName': 'Budi',
    'buyerCity': 'Surabaya',
    'items': [
      {'productName': 'Selendang Tenun Sumba', 'quantity': 2, 'unitPrice': 210000},
    ],
  },
  'recordedStock': 3,
};

ApiMessage agentText(String text, {String id = 'm-text'}) => ApiMessage(id: id, isSeller: false, text: text);

ApiMessage agentCard(String cardType, Json payload, {String? text, String id = 'm-card'}) =>
    ApiMessage(id: id, isSeller: false, text: text, cardType: cardType, cardPayload: payload);

ChatReply reply(List<ApiMessage> messages, {List<ApiStep> steps = const [], bool waitingApproval = false}) =>
    ChatReply(conversationId: 'c1', messages: messages, steps: steps, waitingApproval: waitingApproval);

const salesSummaryPayload = <String, dynamic>{
  'scopeLabel': 'Semua marketplace',
  'periodLabel': 'Desember 2026',
  'basis': 'Dibanding 1–10 November 2026',
  'isSimulated': true,
  'importedAt': null,
  'scope': {'marketplace': null, 'storeId': null, 'productId': null},
  'totals': {
    'current': {'revenue': 5880000, 'orderCount': 41, 'averageOrderValue': 143415, 'itemsSold': 47},
    'previous': {'revenue': 5160000, 'orderCount': 37, 'averageOrderValue': 139459, 'itemsSold': 40},
  },
  'change': {'revenuePct': 14, 'orderCountPct': 10.8, 'averageOrderValuePct': 2.8},
  'topProducts': [],
  'byMarketplace': [
    {'marketplace': 'SHOPEE', 'current': {'revenue': 3120000}, 'revenueChangePct': 22.5},
    {'marketplace': 'TIKTOK_SHOP', 'current': {'revenue': 1120000}, 'revenueChangePct': -32},
  ],
};

/// Penyamaan stok dari server: Selendang stok 3, pesanan 2 → sisa 1 di 3 marketplace.
const stockChangesPayload = [
  {'storeName': 'TenunMamaRia', 'marketplace': 'SHOPEE', 'title': 'Selendang Tenun Sumba', 'from': 3, 'to': 1, 'manual': false},
  {'storeName': 'TenunMamaRia', 'marketplace': 'TOKOPEDIA', 'title': 'Selendang Tenun Sumba', 'from': 3, 'to': 1, 'manual': false},
  {'storeName': 'tenunmamaria', 'marketplace': 'TIKTOK_SHOP', 'title': 'Selendang Tenun Sumba', 'from': 2, 'to': 1, 'manual': false},
];

Json approvalPayload({String riskLevel = 'MEDIUM', String toolName = 'accept_order', bool withStock = false}) => {
      'approvalId': 'apr-1',
      'toolName': toolName,
      'riskLevel': riskLevel,
      'summary': 'Terima pesanan SHP-00412',
      'impact': {
        'orderExternalId': 'SHP-00412',
        'storeName': 'TenunMamaRia',
        'totalAmount': 420000,
        'items': [
          {'productName': 'Selendang Tenun Sumba', 'quantity': 2, 'recordedStock': 3},
        ],
        if (withStock) 'stockChanges': stockChangesPayload,
      },
      'affectedMarketplaces': withStock ? ['SHOPEE', 'TOKOPEDIA', 'TIKTOK_SHOP'] : ['SHOPEE'],
      'requiresDoubleConfirmation': riskLevel == 'HIGH',
      'status': 'PENDING',
      'expiresAt': DateTime.now().add(const Duration(hours: 24)).toUtc().toIso8601String(),
    };

class FakeRulesRepository implements RulesRepository {
  FakeRulesRepository({this.autonomy = AutonomyLevel.alwaysAsk, List<StoreRule>? rules}) : rules = rules ?? [];

  AutonomyLevel autonomy;
  final List<StoreRule> rules;
  final calls = <String>[];

  /// Diisi untuk membuat panggilan tulis berikutnya gagal.
  ApiException? failNext;

  void _maybeFail() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  @override
  Future<RulesOverview> overview() async => RulesOverview(autonomy: autonomy, rules: List.of(rules));

  @override
  Future<AutonomyLevel> setAutonomy(AutonomyLevel level) async {
    calls.add('autonomy:${level.apiValue}');
    _maybeFail();
    return autonomy = level;
  }

  @override
  Future<StoreRule> setActive(String id, bool active) async {
    calls.add('active:$id:$active');
    _maybeFail();
    final i = rules.indexWhere((r) => r.id == id);
    return rules[i] = rules[i].copyWith(active: active);
  }

  @override
  Future<StoreRule> updateParams(String id, Json params) async {
    calls.add('params:$id:$params');
    _maybeFail();
    final i = rules.indexWhere((r) => r.id == id);
    final old = rules[i];
    return rules[i] = StoreRule(id: id, type: old.type, params: params, active: old.active, proposedByAgent: old.proposedByAgent, approved: old.approved, description: 'Diubah: $params');
  }

  @override
  Future<StoreRule> create(RuleType type, Json params, {bool active = true}) async {
    calls.add('create:${type.apiValue}:$params');
    _maybeFail();
    final rule = StoreRule(id: 'r${rules.length + 1}', type: type, params: params, active: active, proposedByAgent: false, approved: true, description: 'Aturan baru ${type.label}');
    rules.add(rule);
    return rule;
  }

  @override
  Future<void> remove(String id) async {
    calls.add('remove:$id');
    _maybeFail();
    rules.removeWhere((r) => r.id == id);
  }
}

const minPriceRule = StoreRule(
  id: 'r-min',
  type: RuleType.minPrice,
  params: {'category': 'Tenun', 'minPrice': 200000},
  active: true,
  proposedByAgent: false,
  approved: true,
  description: 'Harga tenun minimal Rp200.000',
);

const autoAcceptProposal = StoreRule(
  id: 'r-auto',
  type: RuleType.autoAcceptOrderMaxQty,
  params: {'maxQty': 2},
  active: false,
  proposedByAgent: true,
  approved: false,
  description: 'Pesanan ≤ 2 barang boleh diterima otomatis (setelah kamu jawab stok ada)',
);

class FakeAlertsRepository implements AlertsRepository {
  FakeAlertsRepository([List<ProactiveAlertItem>? alerts]) : alerts = alerts ?? [];

  final List<ProactiveAlertItem> alerts;
  final calls = <String>[];

  @override
  Future<List<ProactiveAlertItem>> list() async => List.of(alerts);

  @override
  Future<void> dismiss(String id, {bool acted = false}) async => calls.add('dismiss:$id:$acted');

  @override
  Future<void> mute(ProactiveAlertKind kind, {bool forever = false}) async {
    calls.add('mute:${kind.apiValue}${forever ? ':forever' : ''}');
    if (failNext case final e?) throw e;
    muted.add(kind);
  }

  final muted = <ProactiveAlertKind>{};
  ApiException? failNext;

  @override
  Future<void> unmute(ProactiveAlertKind kind) async {
    calls.add('unmute:${kind.apiValue}');
    muted.remove(kind);
  }

  @override
  Future<Set<ProactiveAlertKind>> mutes() async => {...muted};
}

class FakeProductionRepository implements ProductionRepository {
  FakeProductionRepository([List<ProductionPlan>? plans]) : plans = plans ?? [];

  final List<ProductionPlan> plans;
  final calls = <String>[];

  /// Diisi untuk membuat panggilan tulis berikutnya gagal.
  ApiException? failNext;

  void _maybeFail() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  @override
  Future<List<ProductionPlan>> list() async => List.of(plans);

  @override
  Future<CreatedPlan> create(String productId, {int? quantity}) async {
    calls.add('create:$productId');
    _maybeFail();
    final plan = ProductionPlan(
      id: 'plan${plans.length + 1}',
      productName: 'Selendang Tenun Sumba',
      quantity: quantity ?? 12,
      startBy: DateTime(2026, 12, 10),
      readyAt: DateTime(2026, 12, 31),
      status: PlanStatus.notStarted,
    );
    plans.add(plan);
    return CreatedPlan(plan: plan, summary: 'Rencana produksi 12 Selendang Tenun Sumba disimpan: mulai hari ini, perkiraan siap 31 Des.');
  }

  @override
  Future<ProductionPlan> setStatus(String id, PlanStatus status) async {
    calls.add('status:$id:${status.apiValue}');
    _maybeFail();
    final i = plans.indexWhere((p) => p.id == id);
    return plans[i] = plans[i].copyWith(status: status);
  }
}

const lowStockAlert = ProactiveAlertItem(
  id: 'a1',
  kind: ProactiveAlertKind.lowStock,
  title: 'Selendang Tenun Sumba diperkirakan habis ±10 hari lagi, produksi sudah terlambat',
  actionLabel: 'Lihat prediksi',
  actionCommand: 'Kapan stok Selendang Tenun Sumba habis?',
);

const anomalyAlert = ProactiveAlertItem(
  id: 'a2',
  kind: ProactiveAlertKind.salesAnomaly,
  title: 'Penjualan Kopi Flores Bajawa 250 g di TikTok Shop turun 32% minggu ini',
  actionLabel: 'Cek penyebabnya',
  actionCommand: 'Kenapa penjualan Kopi Flores Bajawa 250 g di TikTok Shop turun minggu ini?',
);

class FakeImportsRepository implements ImportsRepository {
  ImportPreview? nextPreview;
  final calls = <String>[];
  Map<String, String>? lastMapping;

  /// Diisi untuk membuat panggilan berikutnya gagal.
  ApiException? failNext;

  void _maybeFail() {
    final e = failNext;
    failNext = null;
    if (e != null) throw e;
  }

  @override
  Future<ImportPreview> preview(ReportFile file) async {
    calls.add('preview:${file.name}');
    _maybeFail();
    return nextPreview!;
  }

  @override
  Future<ImportResult> importFile(ReportFile file, {required Marketplace marketplace, required String storeName, required Map<String, String> mapping}) async {
    calls.add('import:${file.name}:${marketplace.apiValue}:$storeName');
    lastMapping = Map.of(mapping);
    _maybeFail();
    return ImportResult.fromJson({
      'storeName': storeName,
      'marketplace': marketplace.apiValue,
      'storeCreated': true,
      'ordersImported': 3,
      'ordersAlreadyImported': 0,
      'rowsImported': 4,
      'rowsSkipped': 1,
      'errors': [{'row': 5, 'message': 'Jumlah "0" bukan bilangan bulat positif.'}],
      'unknownStatuses': <String>[],
      'unmatchedProducts': ['Tas Anyaman Misterius'],
      'importedAt': '2026-12-10T02:00:00.000Z',
      'summary': '3 pesanan dari laporan.csv masuk ke toko impor $storeName (${marketplace.label}).',
    });
  }

  /// Riwayat impor (default kosong).
  List<ImportJob> listValue = const [];

  @override
  Future<List<ImportJob>> list() async => listValue;

  @override
  Future<String> template() async => 'tanggal_pesanan,nomor_pesanan,nama_produk,jumlah,harga_satuan,total,status';
}

const draftJson = <String, dynamic>{
  'id': 'd1',
  'draftId': 'd1',
  'title': 'Outer Tenun Modern',
  'description': 'Outer dari kain tenun ikat Sumba, dijahit rapi dengan furing katun.',
  'category': 'Tenun',
  'priceMin': 250000,
  'priceMax': 450000,
  'price': null,
  'initialStock': null,
  'targetMarketplaces': ['TOKOPEDIA'],
  'aiGenerated': true,
  'status': 'DRAFT',
  'trend': {'keyword': 'Outer tenun modern', 'sourceLabel': 'Observasi tim (sintetis)', 'checkedAt': '2026-12-08T00:00:00.000Z', 'isSynthetic': true},
  'isSimulated': true,
};

class FakeListingDraftsRepository implements ListingDraftsRepository {
  Json current = Map.of(draftJson);
  final updates = <Json>[];
  final discarded = <String>[];

  @override
  Future<List<ListingDraft>> list() async => [if (current['status'] == 'DRAFT') ListingDraft.fromJson(current)];

  @override
  Future<ListingDraft> get(String id) async => ListingDraft.fromJson(current);

  @override
  Future<ListingDraft> update(String id, ListingDraftPatch patch) async {
    updates.add(patch.toJson());
    current = {...current, ...patch.toJson()};
    return ListingDraft.fromJson(current);
  }

  @override
  Future<ListingDraft> discard(String id) async {
    discarded.add(id);
    current = {...current, 'status': 'DISCARDED'};
    return ListingDraft.fromJson(current);
  }
}

class FakeSpeechInput implements SpeechInput {
  void Function(String text)? say;
  void Function(String? error)? finish;
  var stopped = 0;

  @override
  Future<void> start({required void Function(String text) onText, required void Function(String? error) onDone}) async {
    say = onText;
    finish = onDone;
  }

  @override
  Future<void> stop() async => stopped++;
}

class FakeGoogleAuth implements GoogleAuth {
  FakeGoogleAuth({this.available = false});

  @override
  bool available;

  /// null = penjual menutup pemilih akun.
  String? token = 'token-google';

  @override
  Future<String?> idToken() async => token;
}

class FakeFacebookAuth implements FacebookAuthGateway {
  FakeFacebookAuth({this.available = false});

  @override
  bool available;

  /// null = penjual membatalkan.
  String? token = 'token-facebook';

  @override
  Future<String?> accessToken() async => token;
}

class FakeActivityRepository implements ActivityRepository {
  /// Halaman per (filter, before). Kunci: 'auto' atau 'actions|a2'.
  final pages = <String, ActivityPage>{};
  final calls = <String>[];

  @override
  Future<ActivityPage> list({ActivityFilter filter = ActivityFilter.actions, String? before, int limit = 30}) async {
    final key = before == null ? filter.apiValue : '${filter.apiValue}|$before';
    calls.add(key);
    return pages[key] ?? const ActivityPage(items: [], nextCursor: null);
  }
}

class FakeAccountRepository implements AccountRepository {
  AgentQuota quotaValue = const AgentQuota(used: 3, limit: 50, remaining: 47);
  StoresOverview storesValue = StoresOverview.fromJson({
    'stores': [
      {'id': 's1', 'name': 'TenunMamaRia', 'marketplace': 'SHOPEE', 'mode': 'SIMULATED', 'productCount': 12, 'orderCount': 40},
      {'id': 's2', 'name': 'Tenun Mama Ria', 'marketplace': 'TOKOPEDIA', 'mode': 'IMPORTED', 'lastImportedAt': '2026-12-01T02:00:00.000Z', 'productCount': 8, 'orderCount': 25},
    ],
    'products': [
      {'name': 'Selendang Tenun Sumba', 'storeIds': ['s1', 's2']},
      {'name': 'Kopi Flores Bajawa 250 g', 'storeIds': ['s1']},
    ],
  });
  AgentCard? dashboardValue;
  final dashboardCalls = <Marketplace?>[];

  @override
  Future<AgentQuota> quota() async => quotaValue;

  @override
  Future<StoresOverview> stores() async => storesValue;

  @override
  Future<AgentCard?> dashboard({Marketplace? marketplace}) async {
    dashboardCalls.add(marketplace);
    return dashboardValue;
  }
}

class Fakes {
  Fakes() : storage = MemorySessionStorage(demoSession);

  final chat = FakeChatRepository();
  final approvals = FakeApprovalsRepository();
  final rules = FakeRulesRepository(rules: [minPriceRule, autoAcceptProposal]);
  final alerts = FakeAlertsRepository();
  final production = FakeProductionRepository();
  final imports = FakeImportsRepository();
  final drafts = FakeListingDraftsRepository();
  final activity = FakeActivityRepository();
  final account = FakeAccountRepository();
  final speech = FakeSpeechInput();
  final demo = FakeDemoRepository();
  FakeGoogleAuth google = FakeGoogleAuth();
  FakeFacebookAuth facebook = FakeFacebookAuth();

  /// File yang "dipilih" penjual (null = batal).
  ReportFile? pickedFile;
  final MemorySessionStorage storage;
  final themeStorage = MemoryThemeModeStorage();

  List<Override> get overrides => [
        sessionStorageProvider.overrideWithValue(storage),
        themeModeStorageProvider.overrideWithValue(themeStorage),
        chatRepositoryProvider.overrideWithValue(chat),
        approvalsRepositoryProvider.overrideWithValue(approvals),
        demoRepositoryProvider.overrideWithValue(demo),
        rulesRepositoryProvider.overrideWithValue(rules),
        alertsRepositoryProvider.overrideWithValue(alerts),
        productionRepositoryProvider.overrideWithValue(production),
        importsRepositoryProvider.overrideWithValue(imports),
        listingDraftsRepositoryProvider.overrideWithValue(drafts),
        activityRepositoryProvider.overrideWithValue(activity),
        accountRepositoryProvider.overrideWithValue(account),
        speechInputProvider.overrideWithValue(speech),
        googleAuthProvider.overrideWithValue(google),
        facebookAuthProvider.overrideWithValue(facebook),
        reportFilePickerProvider.overrideWithValue(() async => pickedFile),
      ];
}
