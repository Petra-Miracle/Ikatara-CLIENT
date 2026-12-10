import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/marketplace.dart';
import '../data/chat_models.dart';
import '../data/fixtures.dart';

/// Keadaan room chat.
class ChatState {
  const ChatState({this.messages = const [], this.showGreetingAlerts = true});

  final List<ChatMessage> messages;

  /// Pesan proaktif saat aplikasi dibuka (bisa disembunyikan).
  final bool showGreetingAlerts;

  bool get isEmpty => messages.isEmpty;

  ChatState copyWith({List<ChatMessage>? messages, bool? showGreetingAlerts}) => ChatState(
        messages: messages ?? this.messages,
        showGreetingAlerts: showGreetingAlerts ?? this.showGreetingAlerts,
      );
}

/// Controller chat fase UI. Jawaban agen diambil dari [DemoFixtures]
/// (DATA CONTOH). Saat API siap, ganti isi [send] dengan `POST /chat`
/// dan dengarkan SSE untuk pesan proaktif.
class ChatController extends Notifier<ChatState> {
  var _seq = 0;

  @override
  ChatState build() => const ChatState();

  String _id(String prefix) => '$prefix-${++_seq}';

  void newConversation() => state = const ChatState(showGreetingAlerts: false);

  void send(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) return;
    final seller = ChatMessage(id: _id('s'), role: ChatRole.seller, text: text);
    state = state.copyWith(messages: [...state.messages, seller], showGreetingAlerts: false);
    state = state.copyWith(messages: [...state.messages, _demoReplyFor(text)]);
  }

  /// Picu pesanan simulasi (setara `POST /demo/orders/simulate`).
  void simulateIncomingOrder() {
    state = state.copyWith(
      messages: [
        ...state.messages,
        ChatMessage(
          id: _id('a'),
          role: ChatRole.agent,
          isProactive: true,
          text: 'Ada pesanan baru. Stok tercatat ${DemoFixtures.stockQuestion.recordedStock}. Barangnya ada?',
          cards: const [DemoFixtures.orderAlert, DemoFixtures.stockQuestion],
        ),
      ],
      showGreetingAlerts: false,
    );
  }

  void answerStock(String orderId, StockAnswer answer) {
    final updated = [
      for (final m in state.messages)
        m.copyWith(cards: [
          for (final c in m.cards)
            if (c is StockQuestionCardData && c.orderId == orderId && c.answer == null) c.answered(answer) else c,
        ]),
    ];
    final reply = switch (answer) {
      StockAnswer.available => ChatMessage(
          id: _id('a'),
          role: ChatRole.agent,
          text: 'Baik. Ini rencananya, menunggu persetujuanmu:',
          cards: const [DemoFixtures.approvalAccept],
        ),
      StockAnswer.outOfStock => ChatMessage(
          id: _id('a'),
          role: ChatRole.agent,
          text: 'Baik. Karena stok habis, ini rencananya. Aksi ini berisiko tinggi:',
          cards: const [DemoFixtures.approvalReject],
        ),
      StockAnswer.partial => ChatMessage(
          id: _id('a'),
          role: ChatRole.agent,
          text: 'Ada berapa barang yang siap? Ketik jumlahnya, misalnya "1".',
        ),
    };
    state = state.copyWith(messages: [...updated, reply]);
  }

  void decideApproval(String approvalId, {required bool approved}) {
    final updated = [
      for (final m in state.messages)
        m.copyWith(cards: [
          for (final c in m.cards)
            if (c is ApprovalCardData && c.id == approvalId)
              c.withState(approved ? ApprovalState.approved : ApprovalState.rejected)
            else
              c,
        ]),
    ];
    final reply = ChatMessage(
      id: _id('a'),
      role: ChatRole.agent,
      text: approved ? 'Selesai! Semua langkah sudah dijalankan.' : 'Oke, rencana itu tidak saya jalankan.',
      stepsSummary: approved ? 'Selesai menjalankan rencana' : null,
    );
    state = state.copyWith(messages: [...updated, reply]);
  }

  ChatMessage _demoReplyFor(String text) {
    final t = text.toLowerCase();
    if (t.contains('draf')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Ini drafnya. Belum dipasang ke marketplace; kamu bisa mengubahnya dulu.',
        cards: const [DemoFixtures.listingDraft],
      );
    }
    if (t.startsWith('/ikatera') || t.contains('omzet')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Omzet TenunMamaRia di Shopee bulan ini naik dibanding bulan lalu.',
        stepsSummary: 'Selesai mengecek 1 toko',
        steps: DemoFixtures.doneSteps,
        cards: const [DemoFixtures.salesSummary],
        followUps: const ['Produk terlaris?', 'Bandingkan semua toko'],
      );
    }
    if (t.contains('terlaris')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Ini 5 produk terlaris. Selendang Tenun Sumba stoknya tinggal sedikit.',
        stepsSummary: 'Selesai mengecek 1 toko',
        cards: const [DemoFixtures.topProducts],
        followUps: const ['Stok apa yang mau habis?'],
      );
    }
    if (t.contains('pesanan')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Ada 1 pesanan baru yang menunggu jawabanmu.',
        cards: const [DemoFixtures.orderAlert, DemoFixtures.stockQuestion],
      );
    }
    if (t.contains('tren') || t.contains('hype')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Ini tren yang belum kamu jual dan cocok dengan tokomu:',
        stepsSummary: 'Selesai membandingkan tren dengan katalogmu',
        cards: [DemoFixtures.trends],
      );
    }
    if (t.contains('stok') || t.contains('habis') || t.contains('produksi')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Ini perkiraan stok yang paling cepat habis:',
        cards: [DemoFixtures.forecast],
      );
    }
    if (t.contains('harga')) {
      return ChatMessage(
        id: _id('a'),
        role: ChatRole.agent,
        text: 'Tidak saya jalankan.',
        cards: const [DemoFixtures.ruleBlocked],
      );
    }
    return ChatMessage(
      id: _id('a'),
      role: ChatRole.agent,
      text: 'Aplikasi ini belum tersambung ke server, jadi saya baru bisa menjawab contoh: '
          'omzet, produk terlaris, pesanan, tren, dan stok.',
    );
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(ChatController.new);

/// Teks yang sedang diketik. Disimpan di provider supaya tidak hilang saat
/// pindah layar atau koneksi putus (AGENTS.md §11.1 butir 11).
class ChatDraftNotifier extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final chatDraftProvider = NotifierProvider<ChatDraftNotifier, String>(ChatDraftNotifier.new);

/// Status koneksi. Fase UI: diubah manual dari galeri; nanti dari klien SSE.
class OfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final offlineProvider = NotifierProvider<OfflineNotifier, bool>(OfflineNotifier.new);

/// Cakupan toko di top bar ("Semua toko ▾"); null = semua.
class ScopeNotifier extends Notifier<Marketplace?> {
  @override
  Marketplace? build() => null;

  void set(Marketplace? value) => state = value;
}

final storeScopeProvider = NotifierProvider<ScopeNotifier, Marketplace?>(ScopeNotifier.new);
