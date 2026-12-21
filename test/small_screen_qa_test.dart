import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/features/activity_log/data/activity_repository.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/imports/data/imports_repository.dart';
import 'package:ikatara/features/production/data/production_repository.dart';

import 'fakes.dart';
import 'proactive_test.dart' show forecastPayload;

/// QA Fase 4: room chat, drawer, dan semua layar menu di HP kecil
/// (360×640 dp), teks diperbesar, keyboard terbuka (layar yang punya kolom
/// ketik), terang & gelap. Tidak boleh ada luapan (garis kuning-hitam).
///
/// Font asli (Plus Jakarta Sans) dimuat supaya lebar teks sama dengan di HP:
/// font bawaan tes menggambar tiap huruf selebar kotak penuh (±1,7× lebih lebar).
Future<void> loadAppFonts() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

const longName = 'Selendang Tenun Ikat Sumba Timur Motif Kuda dan Burung Warna Alam Premium';

/// Data contoh yang cukup ramai untuk tiap layar (nama panjang, banyak item).
Fakes sampleFakes() {
  final f = Fakes();
  f.chat.conversationsValue = [
    ConversationSummary(id: 'c1', title: 'Omzet Shopee bulan ini dibanding bulan lalu untuk semua toko', updatedAt: DateTime(2026, 12, 20)),
    ConversationSummary(id: 'c2', title: 'Cek stok Selendang', updatedAt: DateTime(2026, 12, 18)),
    const ConversationSummary(id: 'c3', title: 'Tren pasar Desember'),
  ];
  f.chat.replies.add(reply([
    agentText('Ini ringkasan omzet semua toko bulan ini.', id: 'm1'),
    agentCard('sales_summary', salesSummaryPayload, id: 'm2'),
    agentCard('forecast', forecastPayload, id: 'm3'),
    agentCard('approval', approvalPayload(riskLevel: 'HIGH', toolName: 'reject_or_cancel_order', withStock: true), id: 'm4'),
  ]));
  f.account.dashboardValue = mapCard('sales_summary', salesSummaryPayload);
  f.approvals.pendingValue = [
    mapCard('approval', approvalPayload(withStock: true)) as ApprovalCardData,
    mapCard('approval', approvalPayload(riskLevel: 'HIGH', toolName: 'reject_or_cancel_order')) as ApprovalCardData,
  ];
  f.production.plans.addAll([
    ProductionPlan(
      id: 'plan1',
      productName: longName,
      quantity: 120,
      startBy: DateTime(2026, 12, 1),
      readyAt: DateTime(2027, 1, 10),
      status: PlanStatus.notStarted,
      basis: 'berdasarkan rata-rata 14 hari terakhir (4 terjual)',
    ),
    ProductionPlan(
      id: 'plan2',
      productName: 'Kopi Flores Bajawa 250 g',
      quantity: 40,
      startBy: DateTime(2026, 12, 20),
      readyAt: DateTime(2026, 12, 23),
      status: PlanStatus.inProgress,
    ),
  ]);
  ActivityItem item(String id, ActivityDecision decision, String summary, DateTime at, {List<Marketplace> marketplaces = const []}) =>
      ActivityItem(
        id: id,
        byAgent: decision != ActivityDecision.approvedBySeller && decision != ActivityDecision.rejectedBySeller,
        decision: decision,
        summary: summary,
        marketplaces: marketplaces,
        createdAt: at,
      );
  f.activity.pages['actions'] = ActivityPage(items: [
    item('a1', ActivityDecision.autoByRule, 'Pesanan TKP-00031 diterima otomatis: 1 Kopi Flores Bajawa 250 g.', DateTime(2026, 12, 10, 9, 30),
        marketplaces: [Marketplace.shopee, Marketplace.tokopedia, Marketplace.tiktokShop]),
    item('a2', ActivityDecision.approvedBySeller, 'Stok $longName sekarang 1 di semua toko.', DateTime(2026, 12, 9, 14, 5)),
    item('a3', ActivityDecision.blockedByRule, 'Tidak dijalankan karena aturan: ubah harga selendang jadi Rp150.000.', DateTime(2026, 12, 9, 8)),
  ], nextCursor: 'a3');
  f.imports.listValue = [
    ImportJob.fromJson({
      'id': 'j1',
      'fileName': 'Laporan_Pesanan_Shopee_Desember_2026_TenunMamaRia.xlsx',
      'storeName': 'Tenun Mama Ria',
      'marketplace': 'SHOPEE',
      'rowsImported': 120,
      'rowsSkipped': 3,
      'createdAt': '2026-12-10T02:00:00.000Z',
      'periodStart': '2026-11-01T00:00:00.000Z',
      'periodEnd': '2026-11-30T00:00:00.000Z',
    })!,
  ];
  return f;
}

Future<GoRouter> pumpSmallApp(
  WidgetTester tester, {
  required double textScale,
  required bool keyboard,
  required bool dark,
}) async {
  // Tiap luapan dicetak lengkap (bukan "Another exception…").
  FlutterError.resetErrorCount();
  tester.view.physicalSize = const Size(360 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  if (keyboard) tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final container = ProviderContainer(overrides: sampleFakes().overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  final router = container.read(routerProvider);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      builder: ikateraAppBuilder,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
  return router;
}

String label(double scale, bool keyboard, bool dark) =>
    '360×640 · teks ${scale}x · ${keyboard ? 'keyboard' : 'tanpa keyboard'} · ${dark ? 'gelap' : 'terang'}';

void main() {
  setUpAll(loadAppFonts);
  const scales = [1.0, 1.3, 1.5];
  const menuScreens = {
    'Ringkasan': AppRoutes.dashboard,
    'Persetujuan': AppRoutes.approvals,
    'Rencana produksi': AppRoutes.production,
    'Aturan toko': AppRoutes.storeRules,
    'Riwayat aktivitas': AppRoutes.activityLog,
    'Toko terhubung': AppRoutes.stores,
    'Unggah laporan': AppRoutes.imports,
    'Pengaturan': AppRoutes.settings,
    'Bantuan': AppRoutes.help,
  };

  for (final scale in scales) {
    for (final dark in [false, true]) {
      // Layar menu tidak punya kolom ketik: tanpa keyboard saja.
      for (final MapEntry(key: name, value: route) in menuScreens.entries) {
        testWidgets('$name · ${label(scale, false, dark)}', (tester) async {
          final router = await pumpSmallApp(tester, textScale: scale, keyboard: false, dark: dark);
          router.go(route);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // Gulir sampai bawah: luapan di bagian bawah juga ketahuan.
          final scrollable = find.byType(Scrollable);
          if (scrollable.evaluate().isNotEmpty) {
            await tester.fling(scrollable.first, const Offset(0, -3000), 3000);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }

      for (final keyboard in [false, true]) {
        testWidgets('Chat kosong · ${label(scale, keyboard, dark)}', (tester) async {
          await pumpSmallApp(tester, textScale: scale, keyboard: keyboard, dark: dark);
          expect(tester.takeException(), isNull);
        });

        testWidgets('Chat berisi kartu · ${label(scale, keyboard, dark)}', (tester) async {
          await pumpSmallApp(tester, textScale: scale, keyboard: false, dark: dark);
          await tester.enterText(find.byType(TextField), 'Omzet bulan ini');
          await tester.pump();
          await tester.tap(find.byTooltip('Kirim'));
          await tester.pumpAndSettle();
          if (keyboard) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
          await tester.fling(find.byType(Scrollable).first, const Offset(0, 3000), 3000);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });

        testWidgets('Drawer + cari · ${label(scale, keyboard, dark)}', (tester) async {
          await pumpSmallApp(tester, textScale: scale, keyboard: false, dark: dark);
          await tester.tap(find.byTooltip('Buka menu'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (keyboard) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          await tester.enterText(find.descendant(of: find.byType(Drawer), matching: find.byType(TextField)), 'stok');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
