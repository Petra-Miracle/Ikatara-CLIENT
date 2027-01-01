import '../../../core/marketplace.dart';
import '../../../core/utils/json.dart';
import '../../../core/widgets/agent_step_timeline.dart';
import '../../approvals/data/approvals_repository.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

/// Mengubah `cardType` + `cardPayload` dari backend menjadi model kartu.
///
/// Kontrak: D:\Ikatara-BACKEND\docs\api.md bagian "Jenis kartu".
/// `cardType` tak dikenal atau payload rusak → [UnknownCardData] (teks biasa),
/// tidak pernah crash (AGENTS.md §11.1 butir 5).
AgentCard? mapCard(String? cardType, Object? payload, {DateTime? now}) {
  if (cardType == null) return null;
  final p = asJson(payload);
  try {
    return switch (cardType) {
      'sales_summary' => _salesSummary(p),
      'top_products' => _topProducts(p),
      'order_list' => _orderList(p),
      'stock_list' => _stockList(p),
      'store_list' => _storeList(p),
      'choice' => ChoiceCardData(
          question: readString(p, 'question') ?? 'Pilih salah satu',
          options: [
            for (final o in asJsonList(p['options']))
              if (readString(o, 'command') case final command?)
                ChoiceOption(label: readString(o, 'label') ?? command, command: command),
          ],
        ),
      'approval' => approvalCardFromJson(p, idKey: 'approvalId', now: now),
      'manual_action' => ManualActionCardData(
          summary: readString(p, 'summary') ?? '',
          checklist: readStrings(p, 'checklist'),
          marketplaces: [for (final m in readStrings(p, 'affectedMarketplaces')) ?Marketplace.tryFromApi(m)],
        ),
      'auto_action' => AutoActionCardData(
          text: readString(p, 'summary') ?? 'Aksi dijalankan otomatis.',
          ruleLabel: readString(p, 'ruleLabel') ?? 'aturan tokomu',
          auditLogId: readString(p, 'auditLogId'),
          canUndo: readBool(p, 'canUndo') && readString(p, 'auditLogId') != null,
          undoableUntil: readDate(p, 'undoableUntil'),
        ),
      'rule_blocked' => RuleBlockedCardData(
          ruleText: readString(p, 'ruleText') ?? 'Diblokir aturan tokomu.',
        ),
      'forecast' => _forecast(p, cardType),
      'trends' => _trends(p, cardType),
      'listing_draft' => ListingDraftCardData(
          draftId: readString(p, 'draftId'),
          title: readString(p, 'title') ?? 'Produk baru',
          description: readString(p, 'description') ?? '',
          category: readString(p, 'category') ?? '-',
          priceMin: readInt(p, 'priceMin'),
          priceMax: readInt(p, 'priceMax'),
          aiGenerated: readBool(p, 'aiGenerated', fallback: true),
          published: readString(p, 'status') == 'PUBLISHED',
          isSimulated: readBool(p, 'isSimulated'),
        ),
      'action_result' => ActionResultCardData(
          approvalId: readString(p, 'approvalId'),
          ok: readBool(p, 'ok'),
          rejected: readBool(p, 'rejected'),
          summary: readString(p, 'summary') ?? '',
        ),
      _ => _unknown(cardType),
    };
  } catch (_) {
    return _unknown(cardType);
  }
}

/// Kartu prediksi (Alur 6). Angka & kalimat dari `services/forecast.ts`;
/// aplikasi hanya membulatkan laju untuk tampilan.
AgentCard _forecast(Json p, String cardType) {
  final suggestion = readString(p, 'suggestion') ?? '';
  final days = readInt(p, 'daysUntilStockout');
  final stockoutDate = readDate(p, 'stockoutDate');
  final startBy = readDate(p, 'startBy');
  final readyAt = readDate(p, 'readyAt');
  // Belum ada penjualan → tidak ada tanggal untuk ditampilkan; cukup kalimatnya.
  if (days == null || stockoutDate == null || startBy == null || readyAt == null) {
    return UnknownCardData(cardType: cardType, fallbackText: suggestion.isEmpty ? 'Belum bisa diperkirakan.' : suggestion);
  }
  final rate = readDouble(p, 'dailyRate') ?? 0;
  final basis = readString(p, 'basis') ?? 'rata-rata penjualan terakhir';
  return ForecastCardData(
    productId: readString(p, 'productId'),
    productName: readString(p, 'productName') ?? 'Produk',
    currentStock: readInt(p, 'stock') ?? 0,
    rateLabel: '±${formatDecimal(rate)} terjual/hari',
    basisLabel: basis.startsWith('berdasarkan ') ? basis.substring('berdasarkan '.length) : basis,
    stockoutLabel: days == 0 ? 'hari ini' : '±$days hari lagi',
    stockoutDate: stockoutDate,
    productionLeadDays: readInt(p, 'productionLeadDays') ?? 0,
    batchSize: readInt(p, 'batchSize') ?? 1,
    startBy: startBy,
    readyAt: readyAt,
    lateByDays: readInt(p, 'lateByDays') ?? 0,
    suggestedQty: readInt(p, 'suggestedQty'),
    suggestion: suggestion,
    projection: [
      for (final pt in asJsonList(p['projection']))
        if ((readDate(pt, 'date'), readInt(pt, 'stock')) case (final date?, final stock?))
          StockPoint(date: date, stock: stock),
    ],
    isSimulated: readBool(p, 'isSimulated'),
  );
}

/// Kartu tren (Alur 3). Tren tanpa sumber/tanggal cek tidak ditampilkan
/// (AGENTS.md §9.2.3: tren wajib bersumber).
AgentCard _trends(Json p, String cardType) {
  final items = [
    for (final t in asJsonList(p['items']))
      if ((readString(t, 'title'), readString(t, 'sourceLabel'), readDate(t, 'checkedAt'))
          case (final title?, final source?, final checkedAt?))
        TrendItem(
          title: title,
          marketplace: Marketplace.tryFromApi(t['marketplace']),
          indicator: readString(t, 'indicator') ?? '',
          reason: readString(t, 'reason') ?? '',
          sourceLabel: source,
          checkedAt: checkedAt,
          growthPct: readDouble(t, 'growthPct'),
          history: [
            for (final h in asJsonList(t['history']))
              ?readInt(h, 'trendScore'),
          ],
        ),
  ];
  if (items.isEmpty) return UnknownCardData(cardType: cardType, fallbackText: 'Belum ada data tren yang bisa ditampilkan.');
  return TrendsCardData(items: items, isSimulated: readBool(p, 'isSimulated'));
}

/// Satu angka desimal gaya Indonesia: 0.2857 → "0,3"; 2.0 → "2".
String formatDecimal(double value) {
  final rounded = (value * 10).round() / 10;
  final text = rounded == rounded.roundToDouble() ? rounded.toStringAsFixed(0) : rounded.toStringAsFixed(1);
  return text.replaceAll('.', ',');
}

UnknownCardData _unknown(String cardType) =>
    UnknownCardData(cardType: cardType, fallbackText: 'Kartu ini belum didukung. Perbarui aplikasi.');

SalesSummaryCardData _salesSummary(Json p) {
  final totals = asJson(p['totals']);
  final current = asJson(totals['current']);
  final previous = asJson(totals['previous']);
  return SalesSummaryCardData(
    scopeLabel: readString(p, 'scopeLabel') ?? 'Semua marketplace',
    periodLabel: readString(p, 'periodLabel') ?? 'bulan ini',
    basis: readString(p, 'basis') ?? '',
    selected: Marketplace.tryFromApi(asJson(p['scope'])['marketplace']),
    revenue: readInt(current, 'revenue') ?? 0,
    previousRevenue: readInt(previous, 'revenue') ?? 0,
    revenueChangePct: readDouble(asJson(p['change']), 'revenuePct'),
    orderCount: readInt(current, 'orderCount') ?? 0,
    averageOrderValue: readInt(current, 'averageOrderValue') ?? 0,
    itemsSold: readInt(current, 'itemsSold') ?? 0,
    byMarketplace: [
      for (final m in asJsonList(p['byMarketplace']))
        if (Marketplace.tryFromApi(m['marketplace']) case final marketplace?)
          MarketplaceRevenue(
            marketplace: marketplace,
            revenue: readInt(asJson(m['current']), 'revenue') ?? 0,
            changePct: readDouble(m, 'revenueChangePct'),
            sharePct: readDouble(m, 'revenueSharePct'),
            daily: _daily(m['daily']),
            monthly: _monthly(m['monthly']),
          ),
    ],
    daily: _daily(p['daily']),
    monthly: _monthly(p['monthly']),
    topProducts: _topItems(p['topProducts']),
    isSimulated: readBool(p, 'isSimulated'),
    importedAt: readDate(p, 'importedAt'),
  );
}

/// Omzet harian "YYYY-MM-DD" → tanggal lokal. Baris tak valid dilewati.
List<DailyRevenuePoint> _daily(Object? raw) => [
  for (final d in asJsonList(raw))
    if ((DateTime.tryParse(readString(d, 'date') ?? ''), readInt(d, 'revenue')) case (final date?, final revenue?))
      DailyRevenuePoint(date: date, revenue: revenue),
];

List<MonthlyRevenuePoint> _monthly(Object? raw) => [
  for (final m in asJsonList(raw))
    if ((readString(m, 'month'), readString(m, 'label'), readInt(m, 'revenue'))
        case (final month?, final label?, final revenue?))
      MonthlyRevenuePoint(month: month, label: label, revenue: revenue, partial: readBool(m, 'partial')),
];

List<TopProductItem> _topItems(Object? raw) {
  final items = asJsonList(raw);
  return [
    for (var i = 0; i < items.length; i++)
      TopProductItem(
        rank: i + 1,
        name: readString(items[i], 'productName') ?? 'Produk',
        unitsSold: readInt(items[i], 'quantity') ?? 0,
        revenue: readInt(items[i], 'revenue') ?? 0,
      ),
  ];
}

TopProductsCardData _topProducts(Json p) {
  return TopProductsCardData(
    scopeLabel: readString(p, 'scopeLabel') ?? 'Semua marketplace',
    periodLabel: readString(p, 'periodLabel') ?? '',
    items: _topItems(p['items']),
    isSimulated: readBool(p, 'isSimulated'),
  );
}

const _orderStatusLabel = {
  'NEW': 'Pesanan baru',
  'ACCEPTED': 'Pesanan diterima, belum dikirim',
  'SHIPPED': 'Pesanan dalam pengiriman',
  'COMPLETED': 'Pesanan selesai',
  'REJECTED': 'Pesanan ditolak',
  'CANCELLED': 'Pesanan dibatalkan',
};

String _itemsLabel(List<Json> items) => items.isEmpty
    ? 'Pesanan'
    : items.map((i) => '${readInt(i, 'quantity') ?? 1}× ${readString(i, 'productName') ?? 'Produk'}').join(', ');

OrderListCardData _orderList(Json p) {
  final orders = asJsonList(p['orders']);
  final isNew = readString(p, 'status') == 'NEW';
  return OrderListCardData(
    statusLabel: _orderStatusLabel[readString(p, 'status')] ?? 'Pesanan',
    orders: [
      for (final o in orders)
        OrderRow(
          number: readString(o, 'externalId') ?? '',
          marketplace: Marketplace.tryFromApi(o['marketplace']),
          storeName: readString(o, 'storeName') ?? '',
          totalAmount: readInt(o, 'totalAmount') ?? 0,
          itemsLabel: _itemsLabel(asJsonList(o['items'])),
          buyerCity: readString(o, 'buyerCity'),
          shipBy: readDate(o, 'shipBy'),
          question: isNew || readString(o, 'status') == 'NEW'
              ? stockQuestionFromOrder(o, recordedStock: readInt(asJsonList(o['items']).firstOrNull ?? const {}, 'recordedStock'))
              : null,
        ),
    ],
    isSimulated: orders.any((o) => readString(o, 'source') == 'SIMULATED'),
  );
}

StockListCardData _stockList(Json p) {
  final listings = asJsonList(p['listings']);
  return StockListCardData(
    listings: [
      for (final l in listings)
        StockRow(
          title: readString(l, 'title') ?? 'Produk',
          marketplace: Marketplace.tryFromApi(l['marketplace']),
          storeName: readString(l, 'storeName') ?? '',
          stock: readInt(l, 'stock') ?? 0,
          price: readInt(l, 'price') ?? 0,
        ),
    ],
    isSimulated: listings.any((l) => readString(l, 'storeMode') == 'SIMULATED'),
  );
}

const _storeModeLabel = {'SIMULATED': 'Simulasi', 'IMPORTED': 'Data impor', 'LIVE': 'Terhubung langsung'};

StoreListCardData _storeList(Json p) {
  final stores = asJsonList(p['stores']);
  return StoreListCardData(
    stores: [
      for (final s in stores)
        StoreRow(
          name: readString(s, 'name') ?? '',
          marketplace: Marketplace.tryFromApi(s['marketplace']),
          modeLabel: _storeModeLabel[readString(s, 'mode')] ?? 'Toko',
          productCount: readInt(s, 'productCount') ?? 0,
          lastImportedAt: readDate(s, 'lastImportedAt'),
        ),
    ],
    isSimulated: stores.any((s) => readString(s, 'mode') == 'SIMULATED'),
  );
}

// ---------- Pesan ----------

/// Pesan dari API → model tampilan, lalu status kartu persetujuan disesuaikan
/// dengan kartu `action_result` yang muncul belakangan di percakapan yang sama.
List<ChatMessage> toChatMessages(List<ApiMessage> messages, {DateTime? now}) {
  final mapped = [
    for (final m in messages)
      ChatMessage(
        id: m.id,
        role: m.isSeller ? ChatRole.seller : ChatRole.agent,
        text: m.text,
        isProactive: m.isProactive,
        feedback: m.feedback,
        cards: [?mapCard(m.cardType, m.cardPayload, now: now)],
      ),
  ];
  return applyApprovalResults(mapped);
}

/// Kartu `approval` di riwayat tersimpan apa adanya (PENDING). Keputusan
/// sesudahnya terlihat dari kartu `action_result` dengan `approvalId` sama.
List<ChatMessage> applyApprovalResults(List<ChatMessage> messages) {
  final decided = <String, ApprovalState>{
    for (final m in messages)
      for (final c in m.cards)
        if (c is ActionResultCardData && c.approvalId != null)
          c.approvalId!: c.rejected ? ApprovalState.rejected : ApprovalState.approved,
  };
  if (decided.isEmpty) return messages;
  return [
    for (final m in messages)
      m.copyWith(cards: [
        for (final c in m.cards)
          if (c is ApprovalCardData && decided[c.id] != null) c.withState(decided[c.id]!) else c,
      ]),
  ];
}

// ---------- Langkah agen ----------

/// Nama langkah dalam bahasa awam (istilah teknis tidak tampil di UI).
const _toolTitles = {
  'get_sales_summary': 'Menghitung omzet',
  'get_top_products': 'Mencari produk terlaris',
  'list_connected_stores': 'Melihat toko terhubung',
  'get_orders': 'Mengecek pesanan',
  'get_stock': 'Mengecek stok tercatat',
  'get_store_products': 'Melihat katalog produkmu',
  'get_store_rules': 'Membaca aturan tokomu',
  'ask_seller_stock_confirmation': 'Mencatat jawaban stokmu',
  'get_market_trends': 'Membaca data tren pasar',
  'find_trend_gaps': 'Membandingkan tren dengan produkmu',
  'create_listing_draft': 'Menyusun draf produk',
  'get_shipping_deadlines': 'Mengecek batas waktu kirim',
  'get_sales_anomalies': 'Mengecek perubahan penjualan',
  'forecast_stockout': 'Memperkirakan stok habis',
  'create_production_plan': 'Menyusun rencana produksi',
  'accept_order': 'Menyiapkan penerimaan pesanan',
  'reject_or_cancel_order': 'Menyiapkan penolakan pesanan',
  'update_stock': 'Menyiapkan perubahan stok',
  'update_price': 'Menyiapkan perubahan harga',
  'set_preorder_mode': 'Menyiapkan mode pre-order',
  'propose_store_rule': 'Menyiapkan usulan aturan',
  'publish_listing': 'Menyiapkan pemasangan produk',
};

/// Nama langkah agen dalam bahasa awam; tool yang belum dikenal → "Langkah agen".
String agentStepTitle(String toolName) => _toolTitles[toolName] ?? 'Langkah agen';

List<AgentStepView> stepViews(List<ApiStep> steps) => [
      for (final s in [...steps]..sort((a, b) => a.index.compareTo(b.index)))
        AgentStepView(
          title: agentStepTitle(s.toolName),
          result: s.resultSummary,
          state: switch (s.status) {
            'FAILED' || 'BLOCKED_BY_RULE' => AgentStepState.failed,
            'WAITING_APPROVAL' => AgentStepState.waitingApproval,
            'SKIPPED' => AgentStepState.pending,
            _ => AgentStepState.done,
          },
        ),
    ];

/// Ringkasan baris status, mis. "Selesai 2 langkah" / "Menunggu persetujuanmu".
String? stepsSummary(List<ApiStep> steps, {required bool waitingApproval}) {
  if (steps.isEmpty) return null;
  if (waitingApproval) return 'Menunggu persetujuanmu';
  final failed = steps.where((s) => s.status == 'FAILED').length;
  final done = steps.where((s) => s.status == 'SUCCESS').length;
  final blocked = steps.where((s) => s.status == 'BLOCKED_BY_RULE').length;
  if (blocked > 0) return 'Ditahan aturan tokomu';
  if (failed > 0) return '$done langkah, $failed gagal';
  return '$done langkah selesai';
}

// ---------- Pesanan masuk (event order.created) ----------

/// Pesanan dari server → kartu pertanyaan stok. null bila datanya tidak lengkap.
StockQuestionCardData? stockQuestionFromOrder(Json order, {required int? recordedStock}) {
  final id = readString(order, 'id');
  final number = readString(order, 'externalId');
  final marketplace = Marketplace.tryFromApi(order['marketplace']);
  final items = asJsonList(order['items']);
  if (id == null || number == null || marketplace == null || items.isEmpty) return null;
  final first = items.first;
  final productName = readString(first, 'productName') ?? 'Produk';
  final others = items.length - 1;
  final buyer = [readString(order, 'buyerName'), readString(order, 'buyerCity')].whereType<String>().join(', ');
  return StockQuestionCardData(
    orderId: id,
    orderNumber: number,
    marketplace: marketplace,
    productName: others > 0 ? '$productName + $others barang lain' : productName,
    quantity: readInt(first, 'quantity') ?? 1,
    recordedStock: recordedStock,
    buyerLabel: buyer.isEmpty ? 'Pembeli' : buyer,
    isSimulated: readString(order, 'source') != 'LIVE',
  );
}

/// Payload `{ order, recordedStock }` → pesan proaktif berisi satu kartu
/// pertanyaan stok (AGENTS.md Alur 2). null bila payload rusak.
ChatMessage? orderAlertMessage(Object? payload, {required String messageId}) {
  final p = asJson(payload);
  final question = stockQuestionFromOrder(asJson(p['order']), recordedStock: readInt(p, 'recordedStock'));
  return question == null ? null : stockQuestionMessage(question, messageId: messageId);
}

ChatMessage stockQuestionMessage(StockQuestionCardData question, {required String messageId}) => ChatMessage(
      id: messageId,
      role: ChatRole.agent,
      isProactive: true,
      text: 'Pesanan baru dari ${question.marketplace.label}',
      cards: [question],
    );

/// Id pesanan di payload `order.created` (untuk mencegah notifikasi ganda).
/// Teks gelembung penjual untuk jawaban stok (sama dengan yang disimpan server).
String stockAnswerText(StockAnswer answer, int? available) => switch (answer) {
      StockAnswer.available => 'Ada',
      StockAnswer.outOfStock => 'Habis',
      StockAnswer.partial => 'Ada ${available ?? 0}',
    };

String? orderIdOf(Object? payload) => readString(asJson(asJson(payload)['order']), 'id');
