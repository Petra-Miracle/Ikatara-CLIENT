import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../app/config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json.dart';
import 'chat_models.dart';

/// Satu pesan dari backend (`POST /chat` / `GET /conversations/:id/messages`).
class ApiMessage {
  const ApiMessage({
    required this.id,
    required this.isSeller,
    this.text,
    this.cardType,
    this.cardPayload,
    this.isProactive = false,
    this.createdAt,
    this.feedback,
  });

  final String id;
  final bool isSeller;
  final String? text;
  final String? cardType;
  final Object? cardPayload;
  final bool isProactive;
  final DateTime? createdAt;
  final MessageFeedback? feedback;

  factory ApiMessage.fromJson(Json json) => ApiMessage(
        id: readString(json, 'id') ?? '',
        isSeller: readString(json, 'role') == 'SELLER',
        text: readString(json, 'text'),
        cardType: readString(json, 'cardType'),
        cardPayload: json['cardPayload'],
        isProactive: readBool(json, 'isProactive'),
        createdAt: readDate(json, 'createdAt'),
        feedback: MessageFeedback.tryFromApi(json['feedback']),
      );
}

/// Langkah agen (timeline).
class ApiStep {
  const ApiStep({required this.index, required this.toolName, required this.status, this.resultSummary});

  final int index;
  final String toolName;

  /// SUCCESS / FAILED / WAITING_APPROVAL / SKIPPED.
  final String status;
  final String? resultSummary;

  factory ApiStep.fromJson(Json json) => ApiStep(
        index: readInt(json, 'index') ?? 0,
        toolName: readString(json, 'toolName') ?? '',
        status: readString(json, 'status') ?? 'SUCCESS',
        resultSummary: readString(json, 'resultSummary'),
      );
}

class ChatReply {
  const ChatReply({required this.conversationId, required this.messages, required this.steps, required this.waitingApproval});

  final String conversationId;

  /// Pesan agen baru saja (pesan penjual sudah tersimpan di server).
  final List<ApiMessage> messages;
  final List<ApiStep> steps;
  final bool waitingApproval;

  factory ChatReply.fromJson(Json json) => ChatReply(
        conversationId: readString(json, 'conversationId') ?? '',
        messages: [for (final m in asJsonList(json['messages'])) ApiMessage.fromJson(m)],
        steps: [for (final s in asJsonList(json['steps'])) ApiStep.fromJson(s)],
        waitingApproval: readString(json, 'taskStatus') == 'WAITING_APPROVAL',
      );
}

class ConversationSummary {
  const ConversationSummary({required this.id, required this.title, this.updatedAt});

  final String id;
  final String title;
  final DateTime? updatedAt;
}

/// Judul lama dari server memuat id internal ("Pesanan cmx…"); cukup "Pesanan".
String _cleanTitle(String title) => title.replaceFirst(RegExp(r' c[a-z0-9]{20,}$'), '');

class ChatRepository {
  const ChatRepository(this._api);

  final ApiClient _api;

  /// `POST /chat`. Kosongkan [conversationId] untuk percakapan baru.
  /// Ditunggu lebih lama (agen + model cadangan). Bila tetap habis waktu, yang
  /// lambat adalah asisten, bukan internet penjual, jadi pesannya dibedakan.
  ///
  /// [marketplace] = pemilih toko di top bar (null = semua). [retry] = "Coba lagi":
  /// server memakai ulang pesan penjual yang belum dijawab, tidak menggandakannya.
  Future<ChatReply> send(String text, {String? conversationId, Marketplace? marketplace, bool retry = false}) async {
    try {
      return await _api.post(
        '/chat',
        body: {'text': text, 'conversationId': ?conversationId, 'marketplace': ?marketplace?.apiValue, if (retry) 'retry': true},
        receiveTimeout: AppConfig.agentReceiveTimeout,
        parse: (data) => ChatReply.fromJson(asJson(data)),
      );
    } on ApiException catch (e) {
      if (e.code == 'TIMEOUT') throw const ApiException(code: 'TIMEOUT', message: agentBusyMessage);
      rethrow;
    }
  }

  static const agentBusyMessage = 'Asisten sedang sibuk. Coba lagi sebentar.';

  /// Jawaban tombol pertanyaan stok (Alur 2). Deterministik di server, tanpa LLM;
  /// hasilnya kartu persetujuan terima/tolak + penyamaan stok di semua toko.
  Future<ChatReply> answerStock(String orderId, StockAnswer answer, {int? available, String? conversationId}) => _api.post(
        '/orders/${Uri.encodeComponent(orderId)}/stock-answer',
        body: {'answer': answer.apiValue, 'available': ?available, 'conversationId': ?conversationId},
        parse: (data) => ChatReply.fromJson(asJson(data)),
      );

  /// "Pasang draf" (Alur 3): hanya membuat usulan `publish_listing` (risiko TINGGI)
  /// di percakapan; tidak ada yang dipasang sebelum disetujui + dikonfirmasi.
  Future<ChatReply> publishDraft(String draftId, List<Marketplace> marketplaces, {String? conversationId}) => _api.post(
        '/listing-drafts/${Uri.encodeComponent(draftId)}/publish',
        body: {'marketplaces': [for (final m in marketplaces) m.apiValue], 'conversationId': ?conversationId},
        parse: (data) => ChatReply.fromJson(asJson(data)),
      );

  /// Tombol "Tandai pre-order" (Alur 6): usulan `set_preorder_mode` (MEDIUM) di percakapan.
  Future<ChatReply> proposePreorder(String productId, {bool enabled = true, String? conversationId}) => _api.post(
        '/products/${Uri.encodeComponent(productId)}/preorder',
        body: {'enabled': enabled, 'conversationId': ?conversationId},
        parse: (data) => ChatReply.fromJson(asJson(data)),
      );

  /// Tombol "Batalkan" pada aksi otomatis: server menyusun aksi kebalikannya
  /// lewat gerbang persetujuan yang sama.
  Future<ChatReply> undoAutoAction(String auditLogId, {String? conversationId}) => _api.post(
        '/activity/${Uri.encodeComponent(auditLogId)}/undo',
        body: {'conversationId': ?conversationId},
        parse: (data) => ChatReply.fromJson(asJson(data)),
      );

  /// Jempol atas/bawah; null = dicabut.
  Future<void> setFeedback(String messageId, MessageFeedback? value) => _api.put(
        '/messages/${Uri.encodeComponent(messageId)}/feedback',
        body: {'value': value?.apiValue},
        parse: (_) {},
      );

  Future<List<ConversationSummary>> conversations() => _api.get(
        '/conversations',
        parse: (data) => [
          for (final c in data is List ? data : const [])
            if (c is Map)
              ConversationSummary(
                id: readString(asJson(c), 'id') ?? '',
                title: _cleanTitle(readString(asJson(c), 'title') ?? 'Percakapan'),
                updatedAt: readDate(asJson(c), 'updatedAt'),
              ),
        ],
      );

  Future<List<ApiMessage>> messages(String conversationId) => _api.get(
        '/conversations/$conversationId/messages',
        query: {'limit': 100},
        parse: (data) => [for (final m in data is List ? data : const []) if (m is Map) ApiMessage.fromJson(asJson(m))],
      );
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository(ref.watch(apiClientProvider)));

/// Endpoint `/demo/*` (hanya ada bila server DEMO_MODE=true).
class DemoRepository {
  const DemoRepository(this._api);

  final ApiClient _api;

  /// Mengembalikan payload yang sama dengan event `order.created`: `{ order, recordedStock }`.
  Future<Json> simulateOrder() => _api.post('/demo/orders/simulate', body: const <String, dynamic>{}, parse: asJson);

  /// `POST /demo/reset`: kembalikan akun demo yang sedang login ke kondisi awal
  /// (percakapan, pesanan simulasi, persetujuan, dan riwayat hasil uji dihapus).
  Future<Json> resetDemo() => _api.post('/demo/reset', body: const <String, dynamic>{}, parse: asJson);
}

final demoRepositoryProvider = Provider<DemoRepository>((ref) => DemoRepository(ref.watch(apiClientProvider)));
