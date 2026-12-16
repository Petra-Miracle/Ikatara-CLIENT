import '../../../core/marketplace.dart';
import '../../../core/risk_level.dart';
import '../../../core/utils/json.dart';
import '../../../core/widgets/agent_step_timeline.dart';

/// Model tampilan chat. Sengaja berupa kelas Dart biasa (bukan JSON mentah):
/// `card_mapper.dart` mengubah `cardType` + `cardPayload` dari backend
/// (lihat D:\Ikatara-BACKEND\docs\api.md) ke kelas-kelas ini.
///
/// Semua angka di kartu adalah nilai JADI dari backend. Aplikasi hanya
/// memformat, tidak menghitung (AGENTS.md §9.2 butir 2).

enum ChatRole { seller, agent }

/// Jempol penjual pada jawaban agen (`PUT /messages/:id/feedback`).
enum MessageFeedback {
  up('UP'),
  down('DOWN');

  const MessageFeedback(this.apiValue);

  final String apiValue;

  static MessageFeedback? tryFromApi(Object? value) {
    for (final f in values) {
      if (f.apiValue == value) return f;
    }
    return null;
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    this.text,
    this.cards = const [],
    this.steps = const [],
    this.stepsSummary,
    this.followUps = const [],
    this.isProactive = false,
    this.failed = false,
    this.retryText,
    this.feedback,
  });

  final String id;
  final ChatRole role;
  final String? text;
  final List<AgentCard> cards;

  /// Langkah agen (timeline yang bisa dibuka/tutup).
  final List<AgentStepView> steps;

  /// Ringkasan baris status, mis. "Selesai mengecek 1 toko".
  final String? stepsSummary;

  /// Chip pertanyaan lanjutan di bawah jawaban.
  final List<String> followUps;

  /// Pesan yang dikirim agen tanpa ditanya (pesanan masuk, peringatan).
  final bool isProactive;

  /// Jawaban gagal (koneksi putus). Pesan penjual tetap tersimpan.
  final bool failed;

  /// Teks yang dikirim ulang saat "Coba lagi" ditekan (hanya bila [failed]).
  final String? retryText;

  /// Jempol yang sudah diberikan; null = belum.
  final MessageFeedback? feedback;

  /// Pesan buatan aplikasi (belum/tidak tersimpan di server) tidak bisa dinilai.
  bool get canRate => role == ChatRole.agent && !failed && id.isNotEmpty && !id.startsWith('local-');

  ChatMessage withFeedback(MessageFeedback? value) => ChatMessage(
        id: id,
        role: role,
        text: text,
        cards: cards,
        steps: steps,
        stepsSummary: stepsSummary,
        followUps: followUps,
        isProactive: isProactive,
        failed: failed,
        retryText: retryText,
        feedback: value,
      );

  /// Lampirkan timeline langkah agen (dari `steps` di respons `POST /chat`).
  ChatMessage withSteps(List<AgentStepView> steps, String? summary) => ChatMessage(
        id: id,
        role: role,
        text: text,
        cards: cards,
        steps: steps,
        stepsSummary: summary,
        followUps: followUps,
        isProactive: isProactive,
        failed: failed,
        retryText: retryText,
        feedback: feedback,
      );

  ChatMessage copyWith({List<AgentCard>? cards, String? text}) => ChatMessage(
        id: id,
        role: role,
        text: text ?? this.text,
        cards: cards ?? this.cards,
        steps: steps,
        stepsSummary: stepsSummary,
        followUps: followUps,
        isProactive: isProactive,
        failed: failed,
        retryText: retryText,
        feedback: feedback,
      );
}

/// Kartu data/aksi di jawaban agen. Satu subkelas = satu `cardType`.
sealed class AgentCard {
  const AgentCard({this.isSimulated = true, this.importedAt});

  /// Data dari simulator → badge "Mode simulasi".
  final bool isSimulated;

  /// Data dari unggahan laporan → badge "Data impor · tanggal".
  final DateTime? importedAt;
}

/// Kartu omzet (`sales_summary`): bulan ini dibanding periode yang sama
/// bulan lalu. Semua angka & persen dari `services/sales.ts` di backend.
class SalesSummaryCardData extends AgentCard {
  const SalesSummaryCardData({
    required this.scopeLabel,
    required this.periodLabel,
    required this.basis,
    required this.revenue,
    required this.previousRevenue,
    required this.revenueChangePct,
    required this.orderCount,
    required this.averageOrderValue,
    required this.itemsSold,
    this.selected,
    this.byMarketplace = const [],
    this.daily = const [],
    this.monthly = const [],
    this.topProducts = const [],
    super.isSimulated,
    super.importedAt,
  });

  /// Mis. "Shopee · TenunMamaRia".
  final String scopeLabel;

  /// Mis. "Desember 2026".
  final String periodLabel;

  /// Dasar perbandingan, ditampilkan apa adanya, mis. "Dibanding 1–10 November 2026".
  final String basis;

  /// Marketplace yang dipilih; null = semua.
  final Marketplace? selected;
  final int revenue;
  final int previousRevenue;

  /// Persen perubahan dari backend (1 desimal); null = belum ada pembanding.
  final double? revenueChangePct;
  final int orderCount;
  final int averageOrderValue;
  final int itemsSold;

  /// Rincian per marketplace (hanya ditampilkan bila lebih dari satu).
  final List<MarketplaceRevenue> byMarketplace;

  /// Omzet harian bulan berjalan (grafik garis), dari backend.
  final List<DailyRevenuePoint> daily;

  /// Omzet bulanan, maks. 6 bulan (grafik batang), dari backend.
  final List<MonthlyRevenuePoint> monthly;

  /// Produk terlaris di cakupan & periode yang sama.
  final List<TopProductItem> topProducts;
}

class MarketplaceRevenue {
  const MarketplaceRevenue({
    required this.marketplace,
    required this.revenue,
    required this.changePct,
    this.sharePct,
    this.daily = const [],
    this.monthly = const [],
  });

  final Marketplace marketplace;
  final int revenue;
  final double? changePct;

  /// Porsi omzet bulan ini (persen dari backend); null = total 0.
  final double? sharePct;
  final List<DailyRevenuePoint> daily;
  final List<MonthlyRevenuePoint> monthly;
}

/// Omzet satu hari (tanggal lokal toko).
class DailyRevenuePoint {
  const DailyRevenuePoint({required this.date, required this.revenue});

  final DateTime date;
  final int revenue;
}

/// Omzet satu bulan. [partial] = bulan berjalan (dihitung sampai hari ini).
class MonthlyRevenuePoint {
  const MonthlyRevenuePoint({required this.month, required this.label, required this.revenue, this.partial = false});

  /// "2026-12".
  final String month;

  /// "Des".
  final String label;
  final int revenue;
  final bool partial;
}

/// Titik garis perkiraan stok (dari services/forecast.ts).
class StockPoint {
  const StockPoint({required this.date, required this.stock});

  final DateTime date;
  final int stock;
}

class TopProductsCardData extends AgentCard {
  const TopProductsCardData({required this.scopeLabel, required this.periodLabel, required this.items, super.isSimulated});

  final String scopeLabel;

  /// Mis. "3 bulan terakhir".
  final String periodLabel;
  final List<TopProductItem> items;
}

class TopProductItem {
  const TopProductItem({required this.rank, required this.name, required this.unitsSold, required this.revenue, this.lowStock});

  final int rank;
  final String name;
  final int unitsSold;
  final int revenue;

  /// Diisi bila stok menipis → penanda "Stok tinggal N".
  final int? lowStock;
}

/// Notifikasi ringkas pesanan baru (melayang / di atas pertanyaan stok).
class OrderAlertCardData extends AgentCard {
  const OrderAlertCardData({required this.marketplace, required this.summary, super.isSimulated});

  final Marketplace marketplace;
  final String summary;
}

enum StockAnswer {
  available('AVAILABLE'),
  outOfStock('OUT_OF_STOCK'),
  partial('PARTIAL');

  const StockAnswer(this.apiValue);

  /// Nilai `answer` di `POST /orders/:id/stock-answer`.
  final String apiValue;
}

class StockQuestionCardData extends AgentCard {
  const StockQuestionCardData({
    required this.orderId,
    required this.orderNumber,
    required this.marketplace,
    required this.productName,
    required this.quantity,
    required this.recordedStock,
    required this.buyerLabel,
    this.answer,
    super.isSimulated,
  });

  final String orderId;

  /// Nomor pesanan di marketplace, mis. "SHP-00042" (dipakai saat bicara ke agen).
  final String orderNumber;
  final Marketplace marketplace;
  final String productName;
  final int quantity;

  /// null = tidak tercatat di toko.
  final int? recordedStock;

  /// Mis. "Budi, Surabaya" (fiktif).
  final String buyerLabel;

  /// Jawaban penjual bila sudah dijawab.
  final StockAnswer? answer;

  /// null = dibuka lagi (mis. server minta jumlah fisik).
  StockQuestionCardData answered(StockAnswer? a) => StockQuestionCardData(
        orderId: orderId,
        orderNumber: orderNumber,
        marketplace: marketplace,
        productName: productName,
        quantity: quantity,
        recordedStock: recordedStock,
        buyerLabel: buyerLabel,
        answer: a,
        isSimulated: isSimulated,
      );
}

enum ApprovalState { pending, approved, rejected, expired }

/// Satu angka usulan yang boleh diganti lewat tombol "Ubah" (dari backend).
class EditableField {
  const EditableField({
    required this.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.isRupiah = false,
  });

  final String key;
  final String label;
  final int value;
  final int min;
  final int max;
  final bool isRupiah;
}

/// Kartu persetujuan (`approval`). Eksekusi hanya terjadi di backend
/// setelah `POST /approvals/:id/approve`.
class ApprovalCardData extends AgentCard {
  const ApprovalCardData({
    required this.id,
    required this.riskLevel,
    required this.title,
    required this.impact,
    this.steps = const [],
    this.affectedMarketplaces = const [],
    this.state = ApprovalState.pending,
    this.expiresAt,
    this.busy = false,
    this.editable = const [],
    super.isSimulated,
  });

  final String id;
  final RiskLevel riskLevel;
  final String title;
  final String impact;
  final List<String> steps;
  final List<Marketplace> affectedMarketplaces;
  final ApprovalState state;
  final DateTime? expiresAt;

  /// Sedang dikirim ke server: tombol dinonaktifkan (cegah klik ganda).
  final bool busy;

  /// Kosong = tidak ada yang bisa diubah, tombol "Ubah" tidak tampil.
  final List<EditableField> editable;

  ApprovalCardData copyWith({ApprovalState? state, bool? busy}) => ApprovalCardData(
        id: id,
        riskLevel: riskLevel,
        title: title,
        impact: impact,
        steps: steps,
        affectedMarketplaces: affectedMarketplaces,
        state: state ?? this.state,
        expiresAt: expiresAt,
        busy: busy ?? this.busy,
        editable: editable,
        isSimulated: isSimulated,
      );

  ApprovalCardData withState(ApprovalState s) => copyWith(state: s, busy: false);
}

class TrendsCardData extends AgentCard {
  const TrendsCardData({required this.items, super.isSimulated});

  final List<TrendItem> items;
}

class TrendItem {
  const TrendItem({
    required this.title,
    required this.marketplace,
    required this.indicator,
    required this.reason,
    required this.sourceLabel,
    required this.checkedAt,
    this.growthPct,
    this.history = const [],
  });

  final String title;

  /// null = lintas marketplace.
  final Marketplace? marketplace;

  /// Mis. "Naik 40% · Nov 2026" (angka dari backend).
  final String indicator;

  /// Arah tren untuk ikon; null = dianggap naik.
  final double? growthPct;
  final String reason;
  final String sourceLabel;
  final DateTime checkedAt;

  /// Riwayat skor tren per periode (urut naik) dari tabel MarketTrend.
  final List<int> history;
}

class ForecastCardData extends AgentCard {
  const ForecastCardData({
    required this.productName,
    required this.currentStock,
    required this.rateLabel,
    required this.basisLabel,
    required this.stockoutLabel,
    required this.stockoutDate,
    required this.productionLeadDays,
    required this.batchSize,
    required this.startBy,
    required this.readyAt,
    required this.lateByDays,
    required this.suggestion,
    this.productId,
    this.suggestedQty,
    this.projection = const [],
    super.isSimulated,
  });

  /// Untuk tombol "Simpan rencana produksi" (POST /production-plans).
  final String? productId;
  final int? suggestedQty;
  final String productName;
  final int currentStock;

  /// Mis. "±0,3 terjual/hari".
  final String rateLabel;

  /// Dasar hitungan, mis. "rata-rata 14 hari terakhir".
  final String basisLabel;

  /// Mis. "±10 hari lagi".
  final String stockoutLabel;
  final DateTime stockoutDate;
  final int productionLeadDays;
  final int batchSize;

  /// Mulai produksi paling lambat.
  final DateTime startBy;
  final DateTime readyAt;

  /// > 0 bila produksi sudah terlambat (dari backend).
  final int lateByDays;
  final String suggestion;

  /// Titik garis perkiraan (hari ini → perkiraan habis), dari backend.
  final List<StockPoint> projection;

  bool get isLate => lateByDays > 0;
}

enum ProactiveAlertKind {
  shippingDeadline('SHIPPING_DEADLINE'),
  salesAnomaly('SALES_ANOMALY'),
  lowStock('LOW_STOCK');

  const ProactiveAlertKind(this.apiValue);

  final String apiValue;

  static ProactiveAlertKind? tryFromApi(Object? value) {
    for (final k in values) {
      if (k.apiValue == value) return k;
    }
    return null;
  }
}

class ProactiveAlertsCardData extends AgentCard {
  const ProactiveAlertsCardData({required this.alerts, super.isSimulated});

  final List<ProactiveAlertItem> alerts;
}

class ProactiveAlertItem {
  const ProactiveAlertItem({
    required this.kind,
    required this.title,
    required this.actionLabel,
    this.id,
    this.actionCommand,
    this.payload = const {},
  });

  /// Id peringatan di server (null untuk data contoh).
  final String? id;
  final ProactiveAlertKind kind;
  final String title;
  final String actionLabel;

  /// Kalimat yang dikirim ke chat saat tombol aksi diketuk (dari backend).
  final String? actionCommand;

  /// Data mentah pemicu (nama produk, marketplace, persen, hari) untuk tampilan ringkas.
  final Json payload;

  /// Kunci untuk membuang peringatan kembar (jenis + judul sama).
  String get sameAsKey => '${kind.apiValue}|$title';

  static ProactiveAlertItem? fromJson(Json json) {
    final kind = ProactiveAlertKind.tryFromApi(json['type']);
    final title = readString(json, 'title');
    if (kind == null || title == null) return null;
    return ProactiveAlertItem(
      id: readString(json, 'id'),
      kind: kind,
      title: title,
      actionLabel: readString(json, 'actionLabel') ?? 'Lihat',
      actionCommand: readString(json, 'actionCommand'),
      payload: asJson(json['payload']),
    );
  }
}

class AutoActionCardData extends AgentCard {
  const AutoActionCardData({
    required this.text,
    required this.ruleLabel,
    this.auditLogId,
    this.canUndo = true,
    this.undoableUntil,
    super.isSimulated,
  });

  /// Id catatan aktivitas untuk `POST /activity/:id/undo`; null = data contoh.
  final String? auditLogId;

  final String text;

  /// Aturan yang mengizinkan, mis. "pesanan ≤ 2 barang".
  final String ruleLabel;
  final bool canUndo;
  final DateTime? undoableUntil;

  /// Tombol "Batalkan" hilang sendiri setelah batas waktunya lewat.
  bool get undoable => canUndo && (undoableUntil == null || undoableUntil!.isAfter(DateTime.now()));
}

class RuleBlockedCardData extends AgentCard {
  const RuleBlockedCardData({required this.ruleText, super.isSimulated});

  /// Mis. "Aturanmu: harga tenun minimal Rp200.000."
  final String ruleText;
}

class ListingDraftCardData extends AgentCard {
  const ListingDraftCardData({
    this.draftId,
    required this.title,
    required this.description,
    required this.category,
    required this.priceMin,
    required this.priceMax,
    this.aiGenerated = true,
    this.published = false,
    super.isSimulated,
  });

  /// null = contoh galeri (tidak bisa dibuka).
  final String? draftId;
  final String title;
  final String description;
  final String category;

  /// Saran harga dari data (backend). null = belum ada data.
  final int? priceMin;
  final int? priceMax;
  final bool aiGenerated;
  final bool published;
}

/// Daftar pesanan (`order_list`).
class OrderListCardData extends AgentCard {
  const OrderListCardData({required this.statusLabel, required this.orders, super.isSimulated});

  /// Mis. "Pesanan baru".
  final String statusLabel;
  final List<OrderRow> orders;
}

class OrderRow {
  const OrderRow({
    required this.number,
    required this.marketplace,
    required this.storeName,
    required this.totalAmount,
    required this.itemsLabel,
    this.buyerCity,
    this.shipBy,
    this.question,
  });

  final String number;
  final Marketplace? marketplace;
  final String storeName;
  final int totalAmount;

  /// Mis. "2× Selendang Tenun Sumba".
  final String itemsLabel;
  final String? buyerCity;
  final DateTime? shipBy;

  /// Terisi hanya untuk pesanan baru: pertanyaan stok yang dibuka tombol "Proses".
  final StockQuestionCardData? question;
}

/// Stok tercatat (`stock_list`). Bisa berbeda dengan stok fisik.
class StockListCardData extends AgentCard {
  const StockListCardData({required this.listings, super.isSimulated});

  final List<StockRow> listings;
}

class StockRow {
  const StockRow({required this.title, required this.marketplace, required this.storeName, required this.stock, required this.price});

  final String title;
  final Marketplace? marketplace;
  final String storeName;
  final int stock;
  final int price;
}

/// Toko terhubung (`store_list`).
class StoreListCardData extends AgentCard {
  const StoreListCardData({required this.stores, super.isSimulated});

  final List<StoreRow> stores;
}

class StoreRow {
  const StoreRow({required this.name, required this.marketplace, required this.modeLabel, required this.productCount, this.lastImportedAt});

  final String name;
  final Marketplace? marketplace;

  /// "Simulasi" / "Data impor" / "Terhubung".
  final String modeLabel;
  final int productCount;
  final DateTime? lastImportedAt;
}

/// Pilihan tombol (`choice`): ketuk = kirim `command` sebagai pesan.
class ChoiceCardData extends AgentCard {
  const ChoiceCardData({required this.question, required this.options}) : super(isSimulated: false);

  final String question;
  final List<ChoiceOption> options;
}

class ChoiceOption {
  const ChoiceOption({required this.label, required this.command});

  final String label;
  final String command;
}

/// Toko mode impor: aksi tidak bisa dijalankan Ikatera, hanya checklist
/// untuk dikerjakan manual di Seller Centre (`manual_action`).
class ManualActionCardData extends AgentCard {
  const ManualActionCardData({required this.summary, required this.checklist, this.marketplaces = const []}) : super(isSimulated: false);

  final String summary;
  final List<String> checklist;
  final List<Marketplace> marketplaces;
}

/// Hasil setelah persetujuan diputuskan (`action_result`).
class ActionResultCardData extends AgentCard {
  const ActionResultCardData({required this.approvalId, required this.ok, required this.summary, this.rejected = false})
      : super(isSimulated: false);

  final String? approvalId;
  final bool ok;
  final String summary;
  final bool rejected;
}

/// `cardType` yang belum dikenal aplikasi: ditampilkan sebagai teks biasa.
class UnknownCardData extends AgentCard {
  const UnknownCardData({required this.cardType, required this.fallbackText, super.isSimulated = false});

  final String cardType;
  final String fallbackText;
}
