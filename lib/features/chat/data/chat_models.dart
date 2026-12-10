import '../../../core/marketplace.dart';
import '../../../core/risk_level.dart';
import '../../../core/widgets/agent_step_timeline.dart';

/// Model tampilan chat. Sengaja berupa kelas Dart biasa (bukan JSON mentah):
/// saat API siap, cukup tambahkan mapper dari `cardType` + `cardPayload`
/// (lihat D:\Ikatara-BACKEND\docs\api.md) ke kelas-kelas ini.
///
/// Semua angka di kartu adalah nilai JADI dari backend. Aplikasi hanya
/// memformat, tidak menghitung (AGENTS.md §9.2 butir 2).

enum ChatRole { seller, agent }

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

class SalesSummaryCardData extends AgentCard {
  const SalesSummaryCardData({
    required this.scopeLabel,
    required this.selected,
    required this.revenueThisMonth,
    required this.revenueLastMonth,
    required this.changePct,
    required this.orderCount,
    required this.averageOrderValue,
    required this.monthlyBars,
    super.isSimulated,
  });

  /// Mis. "TenunMamaRia (Shopee)".
  final String scopeLabel;

  /// Tab aktif; null = "Semua".
  final Marketplace? selected;
  final int revenueThisMonth;
  final int revenueLastMonth;

  /// Persen perubahan dari backend (dibulatkan server).
  final int changePct;
  final int orderCount;
  final int averageOrderValue;

  /// 3 bulan terakhir, urut lama → baru.
  final List<MonthlyBar> monthlyBars;
}

class MonthlyBar {
  const MonthlyBar(this.label, this.revenue);
  final String label;
  final int revenue;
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

enum StockAnswer { available, outOfStock, partial }

class StockQuestionCardData extends AgentCard {
  const StockQuestionCardData({
    required this.orderId,
    required this.marketplace,
    required this.productName,
    required this.quantity,
    required this.recordedStock,
    required this.buyerLabel,
    this.answer,
    super.isSimulated,
  });

  final String orderId;
  final Marketplace marketplace;
  final String productName;
  final int quantity;
  final int recordedStock;

  /// Mis. "Budi, Surabaya" (fiktif).
  final String buyerLabel;

  /// Jawaban penjual bila sudah dijawab.
  final StockAnswer? answer;

  StockQuestionCardData answered(StockAnswer a) => StockQuestionCardData(
        orderId: orderId,
        marketplace: marketplace,
        productName: productName,
        quantity: quantity,
        recordedStock: recordedStock,
        buyerLabel: buyerLabel,
        answer: a,
        isSimulated: isSimulated,
      );
}

enum ApprovalState { pending, approved, rejected }

class ApprovalCardData extends AgentCard {
  const ApprovalCardData({
    required this.id,
    required this.riskLevel,
    required this.title,
    required this.impact,
    this.steps = const [],
    this.affectedMarketplaces = const [],
    this.state = ApprovalState.pending,
    super.isSimulated,
  });

  final String id;
  final RiskLevel riskLevel;
  final String title;
  final String impact;
  final List<String> steps;
  final List<Marketplace> affectedMarketplaces;
  final ApprovalState state;

  ApprovalCardData withState(ApprovalState s) => ApprovalCardData(
        id: id,
        riskLevel: riskLevel,
        title: title,
        impact: impact,
        steps: steps,
        affectedMarketplaces: affectedMarketplaces,
        state: s,
        isSimulated: isSimulated,
      );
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
  });

  final String title;

  /// null = lintas marketplace.
  final Marketplace? marketplace;

  /// Mis. "Penjualan kategori naik 40% dalam 30 hari" (angka dari backend).
  final String indicator;
  final String reason;
  final String sourceLabel;
  final DateTime checkedAt;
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
    super.isSimulated,
  });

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

  bool get isLate => lateByDays > 0;
}

enum ProactiveAlertKind { shippingDeadline, salesAnomaly, lowStock }

class ProactiveAlertsCardData extends AgentCard {
  const ProactiveAlertsCardData({required this.alerts, super.isSimulated});

  final List<ProactiveAlertItem> alerts;
}

class ProactiveAlertItem {
  const ProactiveAlertItem({required this.kind, required this.title, required this.actionLabel});

  final ProactiveAlertKind kind;
  final String title;
  final String actionLabel;
}

class AutoActionCardData extends AgentCard {
  const AutoActionCardData({required this.text, required this.ruleLabel, this.canUndo = true, super.isSimulated});

  final String text;

  /// Aturan yang mengizinkan, mis. "pesanan ≤ 2 barang".
  final String ruleLabel;
  final bool canUndo;
}

class RuleBlockedCardData extends AgentCard {
  const RuleBlockedCardData({required this.ruleText, super.isSimulated});

  /// Mis. "Aturanmu: harga tenun minimal Rp200.000."
  final String ruleText;
}

class ListingDraftCardData extends AgentCard {
  const ListingDraftCardData({
    required this.title,
    required this.description,
    required this.category,
    required this.priceMin,
    required this.priceMax,
    this.aiGenerated = true,
    super.isSimulated,
  });

  final String title;
  final String description;
  final String category;
  final int priceMin;
  final int priceMax;
  final bool aiGenerated;
}

/// `cardType` yang belum dikenal aplikasi: ditampilkan sebagai teks biasa.
class UnknownCardData extends AgentCard {
  const UnknownCardData({required this.cardType, required this.fallbackText, super.isSimulated = false});

  final String cardType;
  final String fallbackText;
}
