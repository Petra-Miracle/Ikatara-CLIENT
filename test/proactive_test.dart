import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/application/alerts_controller.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';
import 'package:ikatara/features/production/application/production_controller.dart';
import 'package:ikatara/features/production/data/production_repository.dart';
import 'package:ikatara/features/production/presentation/production_screen.dart';

import 'fakes.dart';

/// Payload kartu `forecast` persis seperti backend (angka contoh AGENTS.md §15).
const forecastPayload = <String, dynamic>{
  'productId': 'p-sel',
  'productName': 'Selendang Tenun Sumba',
  'stock': 3,
  'dailyRate': 0.2857142857,
  'windowDays': 14,
  'unitsSold': 4,
  'basis': 'berdasarkan rata-rata 14 hari terakhir (4 terjual, gabungan semua marketplace)',
  'daysUntilStockout': 10,
  'stockoutDate': '2026-12-19T16:00:00.000Z',
  'productionLeadDays': 21,
  'batchSize': 4,
  'startBy': '2026-11-25T16:00:00.000Z',
  'readyAt': '2026-12-30T16:00:00.000Z',
  'lateByDays': 14,
  'suggestedQty': 12,
  'status': 'LATE',
  'suggestion': 'Produksi sudah terlambat 14 hari. Sebaiknya mulai buat 12 barang hari ini dan pertimbangkan pre-order.',
  'isEstimate': true,
  'isSimulated': true,
};

void main() {
  group('pemetaan', () {
    test('kartu forecast: laju dibulatkan, dasar hitungan, productId', () {
      final card = mapCard('forecast', forecastPayload) as ForecastCardData;
      expect(card.productId, 'p-sel');
      expect(card.rateLabel, '±0,3 terjual/hari');
      expect(card.basisLabel, 'rata-rata 14 hari terakhir (4 terjual, gabungan semua marketplace)');
      expect(card.stockoutLabel, '±10 hari lagi');
      expect(card.isLate, isTrue);
      expect(card.suggestedQty, 12);
      expect(card.isSimulated, isTrue);
    });

    test('belum ada penjualan → teks biasa berisi kalimat saran', () {
      final card = mapCard('forecast', {
        ...forecastPayload,
        'daysUntilStockout': null,
        'stockoutDate': null,
        'startBy': null,
        'readyAt': null,
        'suggestion': 'Selendang belum terjual dalam 30 hari terakhir, jadi belum bisa diperkirakan kapan habis.',
      });
      expect(card, isA<UnknownCardData>());
      expect((card as UnknownCardData).fallbackText, contains('belum bisa diperkirakan'));
    });

    test('peringatan: jenis tak dikenal diabaikan', () {
      expect(ProactiveAlertItem.fromJson({'id': 'x', 'type': 'SPAM', 'title': 'T'}), isNull);
      final a = ProactiveAlertItem.fromJson({'id': 'a1', 'type': 'LOW_STOCK', 'title': 'T', 'actionCommand': 'C'})!;
      expect((a.kind, a.actionLabel, a.actionCommand), (ProactiveAlertKind.lowStock, 'Lihat', 'C'));
    });

    test('formatDecimal', () {
      expect(formatDecimal(0.2857), '0,3');
      expect(formatDecimal(2.0), '2');
      expect(formatDecimal(1.25), '1,3');
    });
  });

  group('chat', () {
    Future<(ProviderContainer, Fakes)> pump(WidgetTester tester, {List<ProactiveAlertItem> alerts = const []}) async {
      tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      fakes.alerts.alerts.addAll(alerts);
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(builder: ikataraAppBuilder, theme: AppTheme.light(), home: const ChatScreen()),
      ));
      await tester.pumpAndSettle();
      return (container, fakes);
    }

    final bell = find.byTooltip(RegExp('^Notifikasi'));
    Future<void> openBell(WidgetTester tester) async {
      await tester.tap(bell);
      await tester.pumpAndSettle();
    }

    testWidgets('peringatan ada di lonceng, bukan di chat; ketuk → sheet tertutup, kirim kalimat aksi', (tester) async {
      final (container, fakes) = await pump(tester, alerts: [lowStockAlert, anomalyAlert]);
      expect(find.text(lowStockAlert.title), findsNothing);
      // Peringatan yang sudah ada saat aplikasi dibuka tidak memunculkan pesan.
      expect(find.text(ChatScreen.newAlertText), findsNothing);
      expect(find.byTooltip('Notifikasi: 2 baru'), findsOneWidget);

      await openBell(tester);
      expect(find.text('Perlu kamu cek'), findsOneWidget);
      expect(find.text('Tidak ada yang menunggu'), findsOneWidget);
      expect(find.text(lowStockAlert.title), findsOneWidget);

      await tester.tap(find.text(lowStockAlert.title));
      await tester.pumpAndSettle();
      expect(find.text('Perlu kamu cek'), findsNothing);
      expect(fakes.chat.sent, [lowStockAlert.actionCommand]);
      expect(fakes.alerts.calls, ['dismiss:a1:true']);
      expect(container.read(alertsProvider).value, [anomalyAlert]);
    });

    testWidgets('bisukan 24 jam lewat menu ⋮', (tester) async {
      final (container, fakes) = await pump(tester, alerts: [anomalyAlert]);
      await openBell(tester);
      await tester.tap(find.byTooltip('Pilihan lain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bisukan 24 jam'));
      await tester.pumpAndSettle();
      expect(fakes.alerts.calls, ['mute:SALES_ANOMALY']);
      expect(find.textContaining('Belum ada. Ikatara akan memberi tahu'), findsOneWidget);
      expect(find.text('Dibisukan 24 jam.'), findsOneWidget);
    });

    testWidgets('event alert.created menambah peringatan tanpa duplikat', (tester) async {
      final (container, _) = await pump(tester);
      expect(find.byTooltip('Notifikasi'), findsOneWidget);
      container.read(alertsProvider.notifier)
        ..addFromEvent(lowStockAlert)
        ..addFromEvent(lowStockAlert);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifikasi: 1 baru'), findsOneWidget);
      expect(find.text(ChatScreen.newAlertText), findsOneWidget);
      // "Lihat" di pesan itu langsung membuka lonceng.
      await tester.tap(find.widgetWithText(TextButton, 'Lihat'));
      await tester.pumpAndSettle();
      expect(find.text(lowStockAlert.title), findsOneWidget);
    });

    testWidgets('judul ringkas dari payload, kembar disembunyikan & ikut ditutup, maks. 3 baris', (tester) async {
      ProactiveAlertItem anomaly(String id, String mp, double pct) => ProactiveAlertItem.fromJson({
            'id': id,
            'type': 'SALES_ANOMALY',
            'title': 'Penjualan Kopi Flores Bajawa 250 g di $mp turun $pct% minggu ini',
            'actionLabel': 'Cek penyebabnya',
            'actionCommand': 'Kenapa?',
            'payload': {'marketplace': mp, 'productId': 'p-kopi', 'productName': 'Kopi Flores Bajawa 250 g', 'changePct': -pct},
          })!;
      final stock = ProactiveAlertItem.fromJson({
        'id': 's1',
        'type': 'LOW_STOCK',
        'title': 'Selendang Tenun Sumba diperkirakan habis ±14 hari lagi, produksi sudah terlambat',
        'payload': {'productId': 'p-sel', 'productName': 'Selendang Tenun Sumba', 'daysUntilStockout': 14, 'lateByDays': 7},
      })!;
      final ship = ProactiveAlertItem.fromJson({
        'id': 'h1',
        'type': 'SHIPPING_DEADLINE',
        'title': '3 pesanan Shopee harus dikirim, 3 sudah lewat batas kirim',
        'payload': {'marketplace': 'SHOPEE', 'overdue': 3, 'orders': [{}, {}, {}]},
      })!;
      final (container, fakes) = await pump(tester, alerts: [
        anomaly('x1', 'SHOPEE', 44.2),
        anomaly('x2', 'TIKTOK_SHOP', 66.3),
        anomaly('x3', 'SHOPEE', 44.2),
        stock,
        ship,
      ]);
      expect(container.read(alertsProvider).value, hasLength(4));
      await openBell(tester);
      expect(find.text('Shopee · turun 44,2%'), findsOneWidget);
      expect(find.text('Habis ±14 hari · telat produksi'), findsOneWidget);
      expect(find.text('Kirim 3 pesanan Shopee'), findsNothing);
      await tester.tap(find.text('Lihat 1 lainnya'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim 3 pesanan Shopee'), findsOneWidget);
      expect(find.text('3 lewat batas kirim'), findsOneWidget);

      await tester.tap(find.text('Shopee · turun 44,2%'));
      await tester.pumpAndSettle();
      expect(fakes.alerts.calls, ['dismiss:x1:true', 'dismiss:x3:true']);
    });

    testWidgets('kartu prediksi: Perkiraan, terlambat, simpan rencana → POST /production-plans', (tester) async {
      final (container, fakes) = await pump(tester);
      fakes.chat.replies.add(reply([agentCard('forecast', forecastPayload, text: 'Perkiraan: habis ±10 hari lagi.')]));
      await tester.enterText(find.byType(TextField), 'Kapan stok selendang habis?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Perkiraan'), findsWidgets);
      expect(find.textContaining('Terlambat 14 hari'), findsOneWidget);
      expect(find.textContaining('Dasar: rata-rata 14 hari terakhir'), findsOneWidget);

      await tester.ensureVisible(find.text('Simpan rencana'));
      await tester.tap(find.text('Simpan rencana'));
      await tester.pumpAndSettle();
      expect(fakes.production.calls, ['create:p-sel']);
      expect(find.textContaining('Rencana produksi 12 Selendang Tenun Sumba disimpan'), findsOneWidget);
      expect(container.read(productionPlansProvider).value, hasLength(1));

      // Kedua kali: server menolak (sudah ada rencana) → pesan server tampil.
      fakes.production.failNext = const ApiException(code: 'CONFLICT', message: 'Rencana produksi Selendang Tenun Sumba sudah ada.');
      await tester.tap(find.text('Simpan rencana'));
      await tester.pumpAndSettle();
      expect(find.text('Rencana produksi Selendang Tenun Sumba sudah ada.'), findsOneWidget);
    });
  });

  group('layar rencana produksi', () {
    Future<Fakes> pump(WidgetTester tester, List<ProductionPlan> plans, {bool dark = false}) async {
      tester.view.physicalSize = const Size(360 * 3, 900 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      fakes.production.plans.addAll(plans);
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: ikataraAppBuilder,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: const ProductionScreen(),
        ),
      ));
      await tester.pumpAndSettle();
      return fakes;
    }

    final latePlan = ProductionPlan(
      id: 'plan1',
      productName: 'Selendang Tenun Sumba',
      quantity: 12,
      startBy: DateTime(2026, 12, 8),
      readyAt: DateTime(2026, 12, 29),
      status: PlanStatus.notStarted,
      late: true,
      basis: 'berdasarkan rata-rata 14 hari terakhir (4 terjual)',
    );

    testWidgets('kosong → arahan', (tester) async {
      await pump(tester, const []);
      expect(find.text('Belum ada rencana produksi'), findsOneWidget);
    });

    testWidgets('terlambat ditandai; Mulai buat → Sedang dibuat; Tandai selesai → hilang', (tester) async {
      final fakes = await pump(tester, [latePlan]);
      expect(find.text('12 × Selendang Tenun Sumba'), findsOneWidget);
      expect(find.text('Terlambat · mulai 8 Des'), findsOneWidget);
      expect(find.text('Perkiraan siap 29 Des'), findsOneWidget);
      expect(find.textContaining('Perkiraan berdasarkan rata-rata 14 hari'), findsOneWidget);

      await tester.tap(find.text('Mulai buat'));
      await tester.pumpAndSettle();
      expect(fakes.production.calls, ['status:plan1:IN_PROGRESS']);
      expect(find.text('Sedang dibuat'), findsOneWidget);
      expect(find.textContaining('Terlambat'), findsNothing);

      await tester.tap(find.text('Tandai selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada rencana produksi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final dark in [false, true]) {
      testWidgets('nama produk panjang + sedang dibuat tidak meluap di 360dp (${dark ? 'gelap' : 'terang'})', (tester) async {
        const longName = 'Selendang Tenun Ikat Sumba Timur Motif Kuda dan Burung Warna Alam Premium';
        await pump(tester, [
          ProductionPlan(
            id: 'plan2',
            productName: longName,
            quantity: 120,
            startBy: DateTime(2026, 12, 20),
            readyAt: DateTime(2027, 1, 10),
            status: PlanStatus.inProgress,
            basis: 'berdasarkan rata-rata 14 hari terakhir (4 terjual)',
          ),
        ], dark: dark);
        expect(find.text('120 × $longName'), findsOneWidget);
        expect(find.text('Sedang dibuat'), findsOneWidget);
        expect(find.text('Mulai dibuat · target 20 Des'), findsOneWidget);
        expect(find.text('Perkiraan siap 10 Jan'), findsOneWidget);
        expect(find.text('Tandai selesai'), findsOneWidget);
        expect(find.textContaining('Terlambat'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('mode gelap tanpa error', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 900 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes()..production.plans.add(latePlan);
      await tester.pumpWidget(ProviderScope(
        overrides: fakes.overrides,
        child: MaterialApp(builder: ikataraAppBuilder, theme: AppTheme.dark(), home: const ProductionScreen()),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
