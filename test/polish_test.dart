import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/features/activity_log/data/activity_repository.dart';
import 'package:ikatara/features/activity_log/presentation/activity_log_screen.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/application/slash_suggestions.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/presentation/widgets/cards/sales_summary_card.dart';
import 'package:ikatara/features/dashboard/presentation/dashboard_screen.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';
import 'package:ikatara/features/stores/presentation/stores_screen.dart';

import 'fakes.dart';
import 'proactive_test.dart' show forecastPayload;

ActivityItem item(String id, ActivityDecision decision, String summary, {List<Marketplace> marketplaces = const []}) => ActivityItem(
      id: id,
      byAgent: decision != ActivityDecision.approvedBySeller && decision != ActivityDecision.rejectedBySeller,
      decision: decision,
      summary: summary,
      marketplaces: marketplaces,
      createdAt: DateTime(2026, 12, 10, 9, 30),
    );

Future<Fakes> pumpApp(WidgetTester tester, Widget home, {Fakes? fakes, bool dark = false}) async {
  tester.view.physicalSize = const Size(390 * 3, 1700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final f = fakes ?? Fakes();
  final container = ProviderContainer(overrides: f.overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(builder: ikateraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: home),
  ));
  await tester.pumpAndSettle();
  return f;
}

void main() {
  group('teks dampak persetujuan', () {
    test('set_preorder_mode', () {
      final text = approvalImpactText('set_preorder_mode', {
        'productName': 'Selendang Tenun Sumba',
        'listings': [
          {'storeName': 'TenunMamaRia', 'marketplace': 'SHOPEE', 'from': 'ACTIVE', 'to': 'PREORDER'},
        ],
        'manualStores': [
          {'storeName': 'Mama Ria Impor', 'marketplace': 'TIKTOK_SHOP'},
        ],
        'consequence': 'Pembeli tetap bisa memesan; pesanan dikirim setelah barang selesai dibuat.',
      });
      expect(text.split('\n'), [
        'Pembeli tetap bisa memesan; pesanan dikirim setelah barang selesai dibuat.',
        'Diubah di: TenunMamaRia (Shopee)',
        'Ubah manual (data impor): Mama Ria Impor (TikTok Shop)',
      ]);
    });

    test('propose_store_rule: alasan dari kebiasaan (kode)', () {
      final text = approvalImpactText('propose_store_rule', {
        'description': 'Pesanan ≤ 2 barang boleh diterima otomatis',
        'reason': 'Kamu sudah 5× menyetujui pesanan ≤ 2 barang dalam 30 hari terakhir.',
        'consequence': 'Aturan langsung berlaku setelah kamu setujui.',
      });
      expect(text, contains('Alasan: Kamu sudah 5×'));
    });
  });

  testWidgets('kartu prediksi: "Tandai pre-order" → usulan di chat (bukan langsung diubah)', (tester) async {
    final fakes = await pumpApp(tester, const ChatScreen());
    fakes.chat.replies.add(reply([agentCard('forecast', forecastPayload, text: 'Perkiraan: habis ±10 hari lagi.')]));
    await tester.enterText(find.byType(TextField), 'Kapan stok selendang habis?');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    fakes.chat.replies.add(reply([
      agentCard('approval', {
        'approvalId': 'ap-pre',
        'toolName': 'set_preorder_mode',
        'riskLevel': 'MEDIUM',
        'summary': 'Tandai pre-order: Selendang Tenun Sumba di Shopee, Tokopedia, TikTok Shop.',
        'impact': {'productName': 'Selendang Tenun Sumba', 'listings': <Object>[], 'consequence': 'Pembeli tetap bisa memesan.'},
        'affectedMarketplaces': ['SHOPEE', 'TOKOPEDIA', 'TIKTOK_SHOP'],
        'status': 'PENDING',
        'expiresAt': '2099-01-01T00:00:00.000Z',
      }, text: 'Ini usulannya.', id: 'm-ap'),
    ], waitingApproval: true));
    await tester.ensureVisible(find.text('Pre-order'));
    await tester.tap(find.text('Pre-order'));
    await tester.pumpAndSettle();

    expect(fakes.chat.preorderCalls.single.productId, 'p-sel');
    expect(find.text('Tandai Selendang Tenun Sumba sebagai pre-order.'), findsOneWidget);
    expect(find.text('Tandai pre-order: Selendang Tenun Sumba di Shopee, Tokopedia, TikTok Shop.'), findsOneWidget);
  });

  group('riwayat aktivitas', () {
    testWidgets('label keputusan (ikon + teks), filter, muat lagi', (tester) async {
      final fakes = Fakes();
      fakes.activity.pages['actions'] = ActivityPage(items: [
        item('a1', ActivityDecision.autoByRule, 'Pesanan TKP-00031 diterima.', marketplaces: [Marketplace.tokopedia]),
        item('a2', ActivityDecision.approvedBySeller, 'Stok Selendang Tenun Sumba sekarang 1.'),
      ], nextCursor: 'a2');
      fakes.activity.pages['actions|a2'] = ActivityPage(items: [
        item('a3', ActivityDecision.blockedByRule, 'Tidak dijalankan karena aturan: ubah harga selendang jadi Rp150.000.'),
      ], nextCursor: null);
      fakes.activity.pages['auto'] = ActivityPage(items: [item('a1', ActivityDecision.autoByRule, 'Pesanan TKP-00031 diterima.')], nextCursor: null);
      await pumpApp(tester, const ActivityLogScreen(), fakes: fakes);

      expect(find.text('Otomatis sesuai aturanmu'), findsOneWidget);
      expect(find.text('Kamu setujui'), findsWidgets); // chip filter + label
      expect(find.text('Tokopedia'), findsOneWidget);

      await tester.tap(find.text('Muat lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Ditolak aturan toko'), findsOneWidget);
      expect(find.text('Muat lagi'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Otomatis'));
      await tester.pumpAndSettle();
      expect(fakes.activity.calls, ['actions', 'actions|a2', 'auto']);
      expect(find.text('Stok Selendang Tenun Sumba sekarang 1.'), findsNothing);
    });

    test('judul kelompok hari', () {
      final now = DateTime(2026, 12, 21, 10);
      expect(activityDayLabel(DateTime(2026, 12, 21, 0, 5), now), 'Hari ini');
      expect(activityDayLabel(DateTime(2026, 12, 20, 23, 59), now), 'Kemarin');
      expect(activityDayLabel(DateTime(2026, 12, 10, 9, 30), now), '10 Des');
      expect(activityDayLabel(DateTime(2025, 12, 10, 9, 30), now), '10 Des 2025');
    });

    testWidgets('dikelompokkan per hari; kartu menampilkan jam', (tester) async {
      final fakes = Fakes();
      final day1 = item('b1', ActivityDecision.autoByRule, 'Pesanan TKP-00031 diterima.');
      final day2 = ActivityItem(
        id: 'b2',
        byAgent: false,
        decision: ActivityDecision.approvedBySeller,
        summary: 'Stok Selendang Tenun Sumba sekarang 1.',
        marketplaces: const [],
        createdAt: DateTime(2026, 12, 9, 14, 5),
      );
      fakes.activity.pages['actions'] = ActivityPage(items: [day1, day2], nextCursor: null);
      await pumpApp(tester, const ActivityLogScreen(), fakes: fakes);

      final now = DateTime.now();
      expect(find.text(activityDayLabel(day1.createdAt, now)), findsOneWidget);
      expect(find.text(activityDayLabel(day2.createdAt, now)), findsOneWidget);
      expect(find.text('09.30'), findsOneWidget);
      expect(find.text('14.05'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kosong + mode gelap tanpa error', (tester) async {
      await pumpApp(tester, const ActivityLogScreen(), dark: true);
      expect(find.text('Belum ada aktivitas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('akun & toko', () {
    test('katalog autocomplete dari GET /stores', () {
      final catalog = Fakes().account.storesValue.catalog;
      expect(slashSuggestions('/ikatera@tokopedia', catalog: catalog), contains('/ikatera@tokopedia/Tenun Mama Ria'));
      expect(slashSuggestions('/ikatera@shopee/TenunMamaRia/kopi', catalog: catalog), ['/ikatera@shopee/TenunMamaRia/Kopi Flores Bajawa 250 g']);
      expect(slashSuggestions('/ikatera@tiktok', catalog: catalog).where((s) => s.contains('/')), isEmpty);
    });

    testWidgets('toko terhubung: mode simulasi vs data impor', (tester) async {
      await pumpApp(tester, const StoresScreen());
      expect(find.text('TenunMamaRia'), findsOneWidget);
      expect(find.text('Mode simulasi'), findsOneWidget);
      expect(find.textContaining('Data impor'), findsOneWidget);
      expect(find.text('Hanya data laporan.'), findsOneWidget);
      expect(find.text('12 produk · 40 pesanan'), findsOneWidget);
    });

    testWidgets('drawer menampilkan sisa kuota agen', (tester) async {
      await pumpApp(tester, const ChatScreen());
      await tester.tap(find.byTooltip('Buka menu'));
      await tester.pumpAndSettle();
      expect(find.text('Sisa 47/50 pertanyaan hari ini'), findsOneWidget);
    });

    testWidgets('ringkasan: kartu omzet dari backend + filter marketplace', (tester) async {
      final fakes = Fakes();
      fakes.account.dashboardValue = mapCard('sales_summary', salesSummaryPayload);
      await pumpApp(tester, const DashboardScreen(), fakes: fakes);
      expect(find.byType(SalesSummaryCard), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Shopee'));
      await tester.pumpAndSettle();
      expect(fakes.account.dashboardCalls, [null, Marketplace.shopee]);
    });
  });
}
