import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/core/utils/json.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/auth/data/auth_repository.dart';
import 'package:ikatara/features/auth/data/session.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';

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

  @override
  Future<ChatReply> send(String text, {String? conversationId}) async {
    sent.add(text);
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

  @override
  Future<List<ConversationSummary>> conversations() async => const [];

  @override
  Future<List<ApiMessage>> messages(String conversationId) async => const [];
}

class FakeApprovalsRepository implements ApprovalsRepository {
  final approveCalls = <({String id, String key, bool confirmed})>[];
  final rejectCalls = <String>[];
  final approveErrors = <ApiException>[];

  @override
  Future<List<ApprovalCardData>> pending() async => const [];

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
  @override
  Future<Json> simulateOrder() async => orderCreatedPayload;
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

class Fakes {
  Fakes() : storage = MemorySessionStorage(demoSession);

  final chat = FakeChatRepository();
  final approvals = FakeApprovalsRepository();
  final MemorySessionStorage storage;

  List<Override> get overrides => [
        sessionStorageProvider.overrideWithValue(storage),
        chatRepositoryProvider.overrideWithValue(chat),
        approvalsRepositoryProvider.overrideWithValue(approvals),
        demoRepositoryProvider.overrideWithValue(FakeDemoRepository()),
      ];
}
