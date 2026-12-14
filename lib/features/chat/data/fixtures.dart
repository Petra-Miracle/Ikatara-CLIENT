// DATA CONTOH UI — bukan dari backend.
//
// Hanya untuk galeri kartu (mode debug) dan widget test. Chat sungguhan
// memakai data API (lihat card_mapper.dart). Kartu yang backend-nya belum
// ada (tren, prediksi, aturan, draf) juga baru bisa dilihat di sini.
// Angka mengikuti "angka contoh bersama" di AGENTS.md §15.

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

  static final salesSummary = SalesSummaryCardData(
    scopeLabel: 'Semua marketplace',
    periodLabel: 'Desember 2026',
    basis: 'Dibanding 1–9 November 2026',
    revenue: 5880000,
    previousRevenue: 5160000,
    revenueChangePct: 14,
    orderCount: 41,
    averageOrderValue: 143415,
    itemsSold: 47,
    byMarketplace: [
      MarketplaceRevenue(
        marketplace: Marketplace.shopee,
        revenue: 3120000,
        changePct: 22.5,
        sharePct: 53.1,
        monthly: const [
          MonthlyRevenuePoint(month: '2026-10', label: 'Okt', revenue: 7600000),
          MonthlyRevenuePoint(month: '2026-11', label: 'Nov', revenue: 8900000),
          MonthlyRevenuePoint(month: '2026-12', label: 'Des', revenue: 3120000, partial: true),
        ],
      ),
      MarketplaceRevenue(
        marketplace: Marketplace.tokopedia,
        revenue: 1640000,
        changePct: 8,
        sharePct: 27.9,
        monthly: const [
          MonthlyRevenuePoint(month: '2026-10', label: 'Okt', revenue: 3900000),
          MonthlyRevenuePoint(month: '2026-11', label: 'Nov', revenue: 4450000),
          MonthlyRevenuePoint(month: '2026-12', label: 'Des', revenue: 1640000, partial: true),
        ],
      ),
      MarketplaceRevenue(
        marketplace: Marketplace.tiktokShop,
        revenue: 1120000,
        changePct: -32,
        sharePct: 19,
        monthly: const [
          MonthlyRevenuePoint(month: '2026-10', label: 'Okt', revenue: 2700000),
          MonthlyRevenuePoint(month: '2026-11', label: 'Nov', revenue: 3500000),
          MonthlyRevenuePoint(month: '2026-12', label: 'Des', revenue: 1120000, partial: true),
        ],
      ),
    ],
    // Jumlah harian = omzet bulan ini (5.880.000), seperti hitungan backend.
    daily: [
      for (final (i, revenue) in const [520000, 780000, 610000, 450000, 890000, 700000, 640000, 760000, 530000].indexed)
        DailyRevenuePoint(date: DateTime(2026, 12, i + 1), revenue: revenue),
    ],
    monthly: const [
      MonthlyRevenuePoint(month: '2026-10', label: 'Okt', revenue: 14200000),
      MonthlyRevenuePoint(month: '2026-11', label: 'Nov', revenue: 16850000),
      MonthlyRevenuePoint(month: '2026-12', label: 'Des', revenue: 5880000, partial: true),
    ],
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
    orderId: 'ord-412',
    orderNumber: 'SHP-00412',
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
    steps: ['Tolak pesanan di Shopee (alasan: stok habis)', 'Ubah stok Selendang Tenun Sumba menjadi 0 di semua toko'],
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
        history: const [62, 74, 86],
      ),
      TrendItem(
        title: 'Kopi drip bag',
        marketplace: Marketplace.tiktokShop,
        indicator: 'Penjualan kategori naik 35% dalam 30 hari',
        reason: 'Kopi Flores Bajawa-mu laris; versi seduh praktis belum ada.',
        sourceLabel: 'Observasi tim (sintetis)',
        checkedAt: trendCheckedAt,
        history: const [57, 70, 81],
      ),
      TrendItem(
        title: 'Outer tenun modern',
        marketplace: Marketplace.tokopedia,
        indicator: 'Penjualan kategori naik 28% dalam 30 hari',
        reason: 'Cocok dengan keahlian tenunmu.',
        sourceLabel: 'Observasi tim (sintetis)',
        checkedAt: trendCheckedAt,
        history: const [61, 69, 78],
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
    projection: [StockPoint(date: today, stock: 3), StockPoint(date: DateTime(2026, 12, 19), stock: 0)],
  );

  static const proactiveAlerts = ProactiveAlertsCardData(
    alerts: [
      ProactiveAlertItem(
        kind: ProactiveAlertKind.shippingDeadline,
        title: '3 pesanan Shopee dikirim besok',
        actionLabel: 'Siapkan pengiriman',
      ),
      ProactiveAlertItem(
        kind: ProactiveAlertKind.lowStock,
        title: 'Selendang Sumba habis ±10 hari lagi',
        actionLabel: 'Lihat rencana produksi',
      ),
      ProactiveAlertItem(
        kind: ProactiveAlertKind.salesAnomaly,
        title: 'Penjualan kopi TikTok Shop turun 32%',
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

  static final orderList = OrderListCardData(
    statusLabel: 'Pesanan baru',
    orders: [
      OrderRow(
        number: 'SHP-00412',
        marketplace: Marketplace.shopee,
        storeName: 'TenunMamaRia',
        totalAmount: 420000,
        itemsLabel: '2× Selendang Tenun Sumba',
        buyerCity: 'Surabaya',
        shipBy: DateTime(2026, 12, 11, 14),
      ),
    ],
  );

  static const stockList = StockListCardData(
    listings: [
      StockRow(
        title: 'Selendang Tenun Sumba',
        marketplace: Marketplace.shopee,
        storeName: 'TenunMamaRia',
        stock: 3,
        price: 210000,
      ),
      StockRow(
        title: 'Kopi Flores Bajawa 250 g',
        marketplace: Marketplace.tiktokShop,
        storeName: 'KopiNTT',
        stock: 24,
        price: 75000,
      ),
    ],
  );

  static const storeList = StoreListCardData(
    stores: [
      StoreRow(name: 'TenunMamaRia', marketplace: Marketplace.shopee, modeLabel: 'Simulasi', productCount: 12),
      StoreRow(name: 'TenunMamaRia', marketplace: Marketplace.tokopedia, modeLabel: 'Simulasi', productCount: 10),
    ],
  );

  static const choice = ChoiceCardData(
    question: 'Toko yang mana?',
    options: [
      ChoiceOption(label: 'TenunMamaRia', command: '/ikatera@shopee/TenunMamaRia'),
      ChoiceOption(label: 'TenunMamaRiaOutlet', command: '/ikatera@shopee/TenunMamaRiaOutlet'),
    ],
  );

  static const manualAction = ManualActionCardData(
    summary: 'Terima pesanan TKP-00031. Toko ini memakai data impor, jadi lakukan manual di Seller Centre Tokopedia.',
    checklist: ['Buka pesanan TKP-00031', 'Tekan Terima/Proses pesanan'],
    marketplaces: [Marketplace.tokopedia],
  );

  static const actionResult = ActionResultCardData(
    approvalId: 'apr-accept',
    ok: true,
    summary: 'Pesanan SHP-00412 diterima.',
  );

  static const unknown = UnknownCardData(
    cardType: 'weekly_report',
    fallbackText: 'Laporan mingguan belum bisa ditampilkan di versi aplikasi ini.',
  );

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
    text: '3 hal perlu kamu cek hari ini:',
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
    orderList,
    stockList,
    storeList,
    choice,
    manualAction,
    actionResult,
    unknown,
  ];
}
