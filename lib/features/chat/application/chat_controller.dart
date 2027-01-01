import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../../../core/network/api_exception.dart';
import '../../approvals/application/approvals_controller.dart';
import '../../activity_log/application/activity_controller.dart';
import '../../auth/application/session_controller.dart';
import '../../store_rules/application/store_rules_controller.dart';
import '../data/card_mapper.dart';
import '../data/chat_models.dart';
import '../data/chat_repository.dart';
import 'live_steps.dart';

/// Keadaan room chat.
class ChatState {
  const ChatState({this.conversationId, this.messages = const [], this.sending = false, this.loadingHistory = false});

  /// null = percakapan baru (dibuat server saat pesan pertama).
  final String? conversationId;
  final List<ChatMessage> messages;

  /// Menunggu jawaban agen (baris status "sedang bekerja").
  final bool sending;
  final bool loadingHistory;

  bool get isEmpty => messages.isEmpty && !loadingHistory;

  ChatState copyWith({List<ChatMessage>? messages, bool? sending}) => ChatState(
        conversationId: conversationId,
        messages: messages ?? this.messages,
        sending: sending ?? this.sending,
        loadingHistory: loadingHistory,
      );

  ChatState withConversation(String id) =>
      ChatState(conversationId: id, messages: messages, sending: sending, loadingHistory: loadingHistory);
}

/// Controller room chat: `POST /chat`, riwayat percakapan, keputusan
/// persetujuan, dan pesan proaktif dari event SSE.
///
/// Semua angka di kartu berasal dari backend; controller hanya menyusun pesan.
class ChatController extends Notifier<ChatState> {
  var _seq = 0;
  final _seenOrders = <String>{};

  @override
  ChatState build() {
    // Ganti akun / keluar → percakapan lama tidak boleh terlihat.
    ref.listen(currentUserProvider.select((u) => u?.id), (previous, next) {
      if (previous != next) {
        _seenOrders.clear();
        state = const ChatState();
      }
    });
    return const ChatState();
  }

  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  String _id(String prefix) => 'local-$prefix-${++_seq}';

  void _append(ChatMessage message) => state = state.copyWith(messages: [...state.messages, message]);

  ChatMessage _agentText(String text) => ChatMessage(id: _id('a'), role: ChatRole.agent, text: text);

  void _setOffline(bool value) => ref.read(offlineProvider.notifier).set(value);

  void newConversation() => state = const ChatState();

  /// Buka percakapan lama dari drawer.
  Future<void> openConversation(String conversationId) async {
    state = ChatState(conversationId: conversationId, loadingHistory: true);
    try {
      final messages = await _repo.messages(conversationId);
      if (state.conversationId != conversationId) return; // penjual sudah pindah percakapan
      state = ChatState(conversationId: conversationId, messages: toChatMessages(messages));
    } on ApiException catch (e) {
      if (state.conversationId != conversationId) return;
      state = ChatState(conversationId: conversationId, messages: [_agentText(e.message)]);
    }
  }

  Future<void> send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.sending) return;
    _append(ChatMessage(id: _id('s'), role: ChatRole.seller, text: text));
    await _ask(text);
  }

  /// "Coba lagi" pada jawaban yang gagal. Pesan penjual tidak ditambah lagi.
  Future<void> retry(ChatMessage failed) async {
    final text = failed.retryText;
    if (text == null || state.sending) return;
    state = state.copyWith(messages: [for (final m in state.messages) if (m.id != failed.id) m]);
    await _ask(text, retry: true);
  }

  Future<void> _ask(String text, {bool retry = false}) async {
    state = state.copyWith(sending: true);
    ref.read(liveAgentStepsProvider.notifier).clear();
    try {
      _applyReply(await _repo.send(
        text,
        conversationId: state.conversationId,
        marketplace: ref.read(storeScopeProvider),
        retry: retry,
      ));
    } on ApiException catch (e) {
      if (e.isNetwork) _setOffline(true);
      // Gagal sementara → tombol "Coba lagi". Batas harian / input salah → cukup pesan.
      final canRetry = e.isNetwork || e.code == 'AGENT_FAILED' || e.code == 'INTERNAL_ERROR';
      state = state.copyWith(sending: false);
      _append(ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: e.message,
        failed: canRetry,
        retryText: canRetry ? text : null,
      ));
    }
  }

  /// Tambahkan jawaban server (pesan + timeline langkah) ke percakapan.
  void _applyReply(ChatReply reply) {
    _setOffline(false);
    final messages = toChatMessages(reply.messages);
    if (messages.isEmpty) messages.add(_agentText('Selesai.'));
    if (reply.steps.isNotEmpty) {
      messages[0] = messages[0].withSteps(
        stepViews(reply.steps),
        stepsSummary(reply.steps, waitingApproval: reply.waitingApproval),
      );
    }
    state = state.withConversation(reply.conversationId).copyWith(
          messages: applyApprovalResults([...state.messages, ...messages]),
          sending: false,
        );
    if (reply.waitingApproval) ref.invalidate(pendingApprovalsProvider);
    ref.invalidate(conversationsProvider);
  }

  // ---------- Pesanan masuk & pertanyaan stok (Alur 2) ----------

  /// Dari event SSE `order.created` atau tombol "Picu pesanan simulasi".
  /// Pesanan yang sama tidak dimunculkan dua kali.
  void addOrderAlert(Object? payload) {
    final orderId = orderIdOf(payload);
    if (orderId == null || !_seenOrders.add(orderId)) return;
    final message = orderAlertMessage(payload, messageId: _id('order'));
    if (message != null) _append(message);
  }

  /// Tombol "Proses" di daftar pesanan baru → pertanyaan stok yang sama dengan
  /// pesanan masuk. Pertanyaan lama yang belum dijawab diganti, tidak digandakan.
  void askStock(StockQuestionCardData question) {
    bool stale(ChatMessage m) =>
        m.cards.any((c) => c is StockQuestionCardData && c.orderId == question.orderId && c.answer == null);
    state = state.copyWith(messages: [for (final m in state.messages) if (!stale(m)) m]);
    _seenOrders.add(question.orderId);
    _append(stockQuestionMessage(question, messageId: _id('order')));
  }

  Future<void> simulateIncomingOrder() async {
    try {
      addOrderAlert(await ref.read(demoRepositoryProvider).simulateOrder());
    } on ApiException catch (e) {
      _append(_agentText(e.statusCode == 404 ? 'Pesanan simulasi hanya di mode demo.' : e.message));
    }
  }

  /// Jawaban tombol Ada / Habis / Ada sebagian → `POST /orders/:id/stock-answer`.
  /// Server menyusun usulan terima/tolak + penyamaan stok di semua toko; tidak ada
  /// yang berubah sebelum penjual menyetujui (AGENTS.md §9.2 butir 4).
  /// [available] = jumlah barang yang ada, wajib untuk "Ada sebagian".
  Future<void> answerStock(StockQuestionCardData card, StockAnswer answer, {int? available}) async {
    if (card.answer != null || state.sending) return;
    if (answer == StockAnswer.partial && available == null) return;
    _setStockAnswer(card.orderId, answer);
    _append(ChatMessage(id: _id('s'), role: ChatRole.seller, text: stockAnswerText(answer, available)));
    state = state.copyWith(sending: true);
    ref.read(liveAgentStepsProvider.notifier).clear();
    try {
      _applyReply(await _repo.answerStock(card.orderId, answer, available: available, conversationId: state.conversationId));
    } on ApiException catch (e) {
      if (e.isNetwork) _setOffline(true);
      state = state.copyWith(sending: false);
      // Pertanyaan dibuka lagi supaya bisa dijawab ulang (mis. server minta jumlah
      // fisik karena stok tercatat kurang). Pesanan yang sudah diproses tetap tertutup.
      if (e.code != 'CONFLICT') _setStockAnswer(card.orderId, null);
      _append(_agentText(e.code == 'STOCK_COUNT_REQUIRED' ? '${e.message} Ketuk "Ada sebagian" lalu isi jumlahnya.' : e.message));
    }
  }

  void _setStockAnswer(String orderId, StockAnswer? answer) =>
      _replaceCards((c) => c is StockQuestionCardData && c.orderId == orderId ? c.answered(answer) : c);

  // ---------- Draf produk (Alur 3) ----------

  /// Dari layar draf: usulan pemasangan masuk ke percakapan ini sebagai kartu
  /// persetujuan. Error dilempar ke pemanggil (layar draf menampilkannya).
  Future<void> publishDraft(String draftId, List<Marketplace> marketplaces) async {
    final reply = await _repo.publishDraft(draftId, marketplaces, conversationId: state.conversationId);
    _append(ChatMessage(
      id: _id('s'),
      role: ChatRole.seller,
      text: 'Pasang draf ini ke ${marketplaces.map((m) => m.label).join(', ')}.',
    ));
    _applyReply(reply);
  }

  /// "Tandai pre-order" dari kartu prediksi → usulan di percakapan ini.
  Future<void> proposePreorder(ForecastCardData card) async {
    final productId = card.productId;
    if (productId == null) return;
    await _direct(
      'Tandai ${card.productName} sebagai pre-order.',
      (conversationId) => _repo.proposePreorder(productId, conversationId: conversationId),
    );
  }

  /// "Batalkan" aksi otomatis (kartu chat / riwayat aktivitas). [label] = kalimat aksinya.
  Future<void> undoAutoAction(String auditLogId, String label) async {
    await _direct('Batalkan: $label', (conversationId) => _repo.undoAutoAction(auditLogId, conversationId: conversationId));
    ref.invalidate(activityProvider);
  }

  /// Aksi tombol tanpa LLM: gelembung penjual → jawaban server di percakapan ini.
  Future<void> _direct(String sellerText, Future<ChatReply> Function(String? conversationId) call) async {
    if (state.sending) return;
    _append(ChatMessage(id: _id('s'), role: ChatRole.seller, text: sellerText));
    state = state.copyWith(sending: true);
    ref.read(liveAgentStepsProvider.notifier).clear();
    try {
      _applyReply(await call(state.conversationId));
    } on ApiException catch (e) {
      if (e.isNetwork) _setOffline(true);
      state = state.copyWith(sending: false);
      _append(_agentText(e.message));
    }
  }

  // ---------- Penilaian jawaban ----------

  /// Jempol langsung tampil, dikembalikan bila server menolak (error dilempar).
  Future<void> setFeedback(ChatMessage message, MessageFeedback? value) async {
    if (!message.canRate) return;
    void apply(MessageFeedback? f) => state = state.copyWith(
          messages: [for (final m in state.messages) m.id == message.id ? m.withFeedback(f) : m],
        );
    apply(value);
    try {
      await _repo.setFeedback(message.id, value);
    } catch (_) {
      apply(message.feedback);
      rethrow;
    }
  }

  // ---------- Persetujuan ----------

  /// Tombol "Ubah": angka usulan diganti di server, belum ada yang dijalankan.
  Future<void> editApproval(ApprovalCardData card, Map<String, int> values) async {
    if (card.busy || card.state != ApprovalState.pending) return;
    _updateApproval(card.id, (c) => c.copyWith(busy: true));
    try {
      final updated = await ref.read(approvalDeciderProvider).edit(card, values);
      _updateApproval(card.id, (_) => updated);
    } on ApiException catch (e) {
      if (e.isNetwork) _setOffline(true);
      _updateApproval(card.id, (c) => c.copyWith(busy: false));
      _append(_agentText(e.message));
    }
  }

  /// Usulan diubah dari layar Persetujuan → kartu yang sama di chat ikut berubah.
  void replaceApproval(ApprovalCardData updated) => _updateApproval(updated.id, (_) => updated);

  Future<void> decideApproval(ApprovalCardData card, {required bool approved}) async {
    if (card.busy || card.state != ApprovalState.pending) return;
    _updateApproval(card.id, (c) => c.copyWith(busy: true));
    final decider = ref.read(approvalDeciderProvider);
    try {
      if (approved) {
        final outcome = await decider.approve(card);
        _updateApproval(card.id, (c) => c.withState(ApprovalState.approved));
        // Usulan aturan dari agen bisa jadi aturan aktif; riwayat bertambah.
        ref
          ..invalidate(storeRulesProvider)
          ..invalidate(activityProvider);
        _append(ChatMessage(
          id: _id('a'),
          role: ChatRole.agent,
          cards: [ActionResultCardData(approvalId: card.id, ok: outcome.ok, summary: outcome.summary)],
        ));
      } else {
        await decider.reject(card);
        _updateApproval(card.id, (c) => c.withState(ApprovalState.rejected));
        _append(_agentText('Oke, usulan itu tidak saya jalankan.'));
      }
      _setOffline(false);
    } on ApiException catch (e) {
      if (e.isNetwork) _setOffline(true);
      _updateApproval(card.id, (c) => c.copyWith(busy: false));
      _append(_agentText(e.message));
    }
  }

  /// Keputusan dari tempat lain (layar Persetujuan / perangkat lain via SSE).
  void applyApprovalStatus(String approvalId, String status) {
    final next = switch (status) {
      'APPROVED' => ApprovalState.approved,
      'REJECTED' => ApprovalState.rejected,
      'EXPIRED' => ApprovalState.expired,
      _ => null,
    };
    if (next == null) return;
    _updateApproval(approvalId, (c) => c.state == ApprovalState.pending && !c.busy ? c.withState(next) : c);
  }

  void _updateApproval(String id, ApprovalCardData Function(ApprovalCardData) update) =>
      _replaceCards((c) => c is ApprovalCardData && c.id == id ? update(c) : c);

  void _replaceCards(AgentCard Function(AgentCard) update) {
    state = state.copyWith(messages: [
      for (final m in state.messages) m.cards.isEmpty ? m : m.copyWith(cards: [for (final c in m.cards) update(c)]),
    ]);
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(ChatController.new);

/// Daftar percakapan untuk drawer (`GET /conversations`).
final conversationsProvider = FutureProvider<List<ConversationSummary>>((ref) async {
  if (ref.watch(sessionProvider).value == null) return const [];
  return ref.watch(chatRepositoryProvider).conversations();
});

/// Teks yang sedang diketik. Disimpan di provider supaya tidak hilang saat
/// pindah layar atau koneksi putus (AGENTS.md §11.1 butir 11).
class ChatDraftNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final chatDraftProvider = NotifierProvider<ChatDraftNotifier, String>(ChatDraftNotifier.new);

/// Status koneksi: diisi klien real-time dan kegagalan jaringan saat chat.
class OfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (state != value) state = value;
  }
}

final offlineProvider = NotifierProvider<OfflineNotifier, bool>(OfflineNotifier.new);

/// Cakupan toko di top bar ("Semua toko ▾"); null = semua.
class ScopeNotifier extends Notifier<Marketplace?> {
  @override
  Marketplace? build() => null;

  void set(Marketplace? value) => state = value;
}

final storeScopeProvider = NotifierProvider<ScopeNotifier, Marketplace?>(ScopeNotifier.new);
