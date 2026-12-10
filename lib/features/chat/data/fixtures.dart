// DATA CONTOH UI — bukan dari backend.
//
// Dipakai selama fase UI (backend baru punya GET /health). Angka mengikuti
// "angka contoh bersama" di AGENTS.md §15 dan data seed backend, supaya
// mockup, seed, dan video demo konsisten. Semua kartu bertanda simulasi.
// Hapus/ganti dengan data API saat endpoint chat siap.

import '../../../core/marketplace.dart';
import '../../../core/risk_level.dart';
import '../../../core/widgets/agent_step_timeline.dart';
import 'chat_models.dart';

class DemoFixtures {
  const DemoFixtures._();

  /// "Hari ini" untuk data contoh.
  static final today = DateTime(2026, 12, 9);
  static final trendCheckedAt = DateTime(2026, 12, 8);

  static const sellerName = 'Mama Ria';

  static const salesSummary = SalesSummaryCardData(
    scopeLabel: 'TenunMamaRia (Shopee)',
    selected: Marketplace.shopee,
    revenueThisMonth: 5880000,
    revenueLastMonth: 5160000,
    changePct: 14,
    orderCount: 41,
    averageOrderValue: 143414,
    monthlyBars: [MonthlyBar('Okt', 4720000), MonthlyBar('Nov', 5160000), MonthlyBar('Des', 5880000)],
  );

  static const topProducts = TopProductsCardData(
    scopeLabel: 'TenunMamaRia (Shopee)',
    periodLabel: '3 bulan terakhir',
    items: [
      TopProductItem(rank: 1, name: 'Kopi Flores Bajawa 250 g', unitsSold: 118, revenue: 8850000),
      TopProductItem(rank: 2, name: 'Kopi Manggarai Arabika 250 g', unitsSold: 64, revenue: 4608000),
      TopProductItem(rank: 3, name: 'Selendang Tenun Sumba', unitsSold: 28, revenue: 5880000, lowStock: 3),
      TopProductItem(rank: 4, name: 'Tas Anyaman Lontar', unitsSold: 26, revenue: 4290000),
      TopProductItem(rank: 5, name: 'Gelang Manik Sumba', unitsSold: 31, revenue: 1395000),
    ],
  );

  static const orderAlert = OrderAlertCardData(
    marketplace: Marketplace.shopee,
    summary: 'Pesanan baru dari Shopee: 2 Selendang Tenun Sumba',
  );

  static const stockQuestion = StockQuestionCardData(
    orderId: 'SHP-00412',
    marketplace: Marketplace.shopee,
    productName: 'Selendang Tenun Sumba',
    quantity: 2,
    recordedStock: 3,
    buyerLabel: 'Budi, Surabaya',
  );

  static const approvalAccept = ApprovalCardData(
    id: 'apr-accept',
    riskLevel: RiskLevel.medium,
    title: 'Terima pesanan & samakan stok',
    impact: 'Stok Selendang Tenun Sumba 3 → 1 di semua toko.',
    steps: [
      'Terima pesanan di Shopee',
      'Kurangi stok Selendang Tenun Sumba: 3 → 1',
      'Samakan stok di Tokopedia dan TikTok Shop menjadi 1',
    ],
    affectedMarketplaces: [Marketplace.shopee, Marketplace.tokopedia, Marketplace.tiktokShop],
  );

  static const approvalReject = ApprovalCardData(
    id: 'apr-reject',
    riskLevel: RiskLevel.high,
    title: 'Tolak pesanan karena stok habis',
    impact: 'Pesanan ditolak dan pembeli diberi tahu. Stok jadi 0 di semua toko.',
    steps: [
      'Tolak pesanan di Shopee (alasan: stok habis)',
      'Ubah stok Selendang Tenun Sumba menjadi 0 di semua toko',
    ],
    affectedMarketplaces: [Marketplace.shopee, Marketplace.tokopedia, Marketplace.tiktokShop],
  );

  static final trends = TrendsCardData(
    items: [
      TrendItem(
        title: 'Tas anyaman mini',
        marketplace: Marketplace.shopee,
        indicator: 'Penjualan kategori naik 40% dalam 30 hari',
        reason: 'Kamu sudah menjual Tas Anyaman Lontar.',
        sourceLabel: 'Observasi tim (sintetis)',
        checkedAt: trendCheckedAt,
      ),
      TrendItem(
        title: 'Kopi drip bag',
        marketplace: Marketplace.tiktokShop,
        indicator: 'Penjualan kategori naik 35% dalam 30 hari',
        reason: 'Kopi Flores Bajawa-mu laris; versi seduh praktis belum ada.',
        sourceLabel: 'Observasi tim (sintetis)',
        checkedAt: trendCheckedAt,
      ),
      TrendItem(
        title: 'Outer tenun modern',
        marketplace: Marketplace.tokopedia,
        indicator: 'Penjualan kategori naik 28% dalam 30 hari',
        reason: 'Cocok dengan keahlian tenunmu.',
        sourceLabel: 'Observasi tim (sintetis)',
        checkedAt: trendCheckedAt,
      ),
    ],
  );

  static final forecast = ForecastCardData(
    productName: 'Selendang Tenun Sumba',
    currentStock: 3,
    rateLabel: '±0,3 terjual/hari',
    basisLabel: 'rata-rata 14 hari terakhir (4 terjual)',
    stockoutLabel: '±10 hari lagi',
    stockoutDate: DateTime(2026, 12, 19),
    productionLeadDays: 21,
    batchSize: 4,
    startBy: DateTime(2026, 11, 25),
    readyAt: DateTime(2026, 12, 30),
    lateByDays: 14,
    suggestion: 'Mulai tenun 12 selendang hari ini. Selama 19–30 Des stok bisa kosong, pertimbangkan pre-order.',
  );

  static const proactiveAlerts = ProactiveAlertsCardData(
    alerts: [
      ProactiveAlertItem(
        kind: ProactiveAlertKind.shippingDeadline,
        title: '3 pesanan Shopee harus dikirim besok',
        actionLabel: 'Siapkan pengiriman',
      ),
      ProactiveAlertItem(
        kind: ProactiveAlertKind.lowStock,
        title: 'Selendang Tenun Sumba diperkirakan habis ±10 hari lagi',
        actionLabel: 'Lihat rencana produksi',
      ),
      ProactiveAlertItem(
        kind: ProactiveAlertKind.salesAnomaly,
        title: 'Penjualan kopi di TikTok Shop turun 32% minggu ini',
        actionLabel: 'Cek penyebabnya',
      ),
    ],
  );

  static const autoAction = AutoActionCardData(
    text: 'Saya terima otomatis pesanan 1 Kopi Flores Bajawa 250 g dari Tokopedia.',
    ruleLabel: 'pesanan ≤ 2 barang',
  );

  static const ruleBlocked = RuleBlockedCardData(ruleText: 'Aturanmu: harga tenun minimal Rp200.000.');

  static const listingDraft = ListingDraftCardData(
    title: 'Tas Anyaman Lontar Mini',
    description: 'Tas mini dari daun lontar, dianyam tangan oleh pengrajin NTT. Ringan dan cocok untuk jalan-jalan.',
    category: 'Anyaman',
    priceMin: 85000,
    priceMax: 150000,
  );

  static const unknown = UnknownCardData(cardType: 'weekly_report', fallbackText: 'Laporan mingguan belum bisa ditampilkan di versi aplikasi ini.');

  static const doneSteps = [
    AgentStepView(title: 'Membaca perintah', result: 'Toko TenunMamaRia di Shopee', state: AgentStepState.done),
    AgentStepView(title: 'Menghitung omzet', result: 'Bulan ini vs bulan lalu', state: AgentStepState.done),
    AgentStepView(title: 'Mencari produk terlaris', result: '5 produk teratas', state: AgentStepState.done),
  ];

  /// Pesan pembuka saat aplikasi dibuka: agen menyapa duluan (Alur 5).
  static const greetingAlerts = ChatMessage(
    id: 'proactive-1',
    role: ChatRole.agent,
    isProactive: true,
    text: 'Selamat pagi, Mama Ria. Ada 3 hal yang perlu perhatianmu hari ini:',
    cards: [proactiveAlerts],
  );

  /// Isi percakapan contoh untuk galeri kartu & pengujian.
  static List<AgentCard> allCards() => [
        salesSummary,
        topProducts,
        orderAlert,
        stockQuestion,
        approvalAccept,
        approvalReject,
        trends,
        forecast,
        proactiveAlerts,
        autoAction,
        ruleBlocked,
        listingDraft,
        unknown,
      ];

  static const recentConversations = ['Omzet Shopee November', 'Tren tas anyaman'];
}
