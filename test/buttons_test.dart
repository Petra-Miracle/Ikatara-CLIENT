import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/activity_log/data/activity_repository.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/application/chat_controller.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';

import 'fakes.dart';

/// Semua tombol & isian benar-benar berfungsi (bukan "segera hadir").
Future<ProviderContainer> pumpRouted(WidgetTester tester, Fakes fakes, {String? at}) async {
  tester.view.physicalSize = const Size(390 * 3, 1500 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: fakes.overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  final router = container.read(routerProvider);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(builder: ikateraAppBuilder, theme: AppTheme.light(), routerConfig: router),
  ));
  await tester.pumpAndSettle();
  if (at != null) {
    router.push(at);
    await tester.pumpAndSettle();
  }
  return container;
}

Map<String, dynamic> editableApproval({int price = 230000, String idKey = 'approvalId'}) => {
      idKey: 'apr-9',
      'toolName': 'update_price',
      'riskLevel': 'HIGH',
      'summary': 'Ubah harga jadi $price',
      'impact': {'title': 'Selendang', 'from': 210000, 'to': price, 'changePct': 9.5},
      'affectedMarketplaces': ['SHOPEE'],
      'status': 'PENDING',
      'expiresAt': DateTime.now().add(const Duration(hours: 5)).toUtc().toIso8601String(),
      'editable': [
        {'key': 'price', 'label': 'Harga baru', 'value': price, 'min': 1000, 'max': 1000000, 'unit': 'rupiah'},
      ],
    };

Future<void> ask(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump();
  await tester.tap(find.byTooltip('Kirim'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cakupan toko & coba lagi ikut dikirim ke server', (tester) async {
    final fakes = Fakes();
    fakes.chat.replies.add(const ApiException(code: 'AGENT_FAILED', message: 'Asisten sibuk.'));
    final container = await pumpRouted(tester, fakes);
    container.read(storeScopeProvider.notifier).set(Marketplace.shopee);
    await ask(tester, 'omzet bulan ini');
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(fakes.chat.sendCalls, [
      (text: 'omzet bulan ini', marketplace: Marketplace.shopee, retry: false),
      (text: 'omzet bulan ini', marketplace: Marketplace.shopee, retry: true),
    ]);
  });

  testWidgets('mikrofon: ucapan mengisi kolom, tidak langsung terkirim', (tester) async {
    final fakes = Fakes();
    await pumpRouted(tester, fakes);
    await tester.tap(find.byTooltip('Bicara'));
    await tester.pump();
    expect(find.text('Mendengarkan...'), findsOneWidget);
    fakes.speech.say!('ada pesanan baru');
    await tester.pump();
    expect(find.text('ada pesanan baru'), findsOneWidget);
    await tester.tap(find.byTooltip('Berhenti bicara'));
    await tester.pump();
    expect(fakes.speech.stopped, 1);
    expect(fakes.chat.sent, isEmpty);
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pumpAndSettle();
    expect(fakes.chat.sent, ['ada pesanan baru']);
    // Hasil yang telat tidak mengisi kolom lagi.
    fakes.speech.say!('telat');
    await tester.pump();
    expect(find.text('telat'), findsNothing);
  });

  testWidgets('mikrofon gagal → pesan jelas, tombol kembali normal', (tester) async {
    final fakes = Fakes();
    await pumpRouted(tester, fakes);
    await tester.tap(find.byTooltip('Bicara'));
    await tester.pump();
    fakes.speech.finish!('Izinkan mikrofon untuk Ikatera di Setelan HP.');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Izinkan mikrofon'), findsOneWidget);
    expect(find.byTooltip('Bicara'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('jempol tersimpan, ketuk lagi mencabut, gagal dikembalikan', (tester) async {
    final fakes = Fakes();
    final container = await pumpRouted(tester, fakes);
    await ask(tester, 'halo');
    MessageFeedback? current() => container.read(chatControllerProvider).messages.last.feedback;
    await tester.tap(find.byTooltip('Jawaban bagus'));
    await tester.pumpAndSettle();
    expect(current(), MessageFeedback.up);
    await tester.tap(find.byTooltip('Jawaban bagus'));
    await tester.pumpAndSettle();
    expect(fakes.chat.feedbackCalls, [('m-text', MessageFeedback.up), ('m-text', null)]);
    fakes.chat.feedbackError = const ApiException(code: 'X', message: 'Gagal menyimpan.');
    await tester.tap(find.byTooltip('Jawaban kurang tepat'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(current(), isNull);
    expect(find.text('Gagal menyimpan.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('"Batalkan" aksi otomatis → kartu persetujuan pembatalan', (tester) async {
    final fakes = Fakes();
    fakes.chat.replies.addAll([
      reply([
        agentCard('auto_action', {
          'summary': 'Pesanan SHP-1 diterima',
          'ruleLabel': 'pesanan ≤ 2',
          'auditLogId': 'log-1',
          'canUndo': true,
          'undoableUntil': DateTime.now().add(const Duration(hours: 1)).toUtc().toIso8601String(),
        }),
      ]),
      reply([agentCard('approval', approvalPayload(riskLevel: 'HIGH', toolName: 'reject_or_cancel_order'))], waitingApproval: true),
    ]);
    await pumpRouted(tester, fakes);
    await ask(tester, 'halo');
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(fakes.chat.undoCalls, ['log-1']);
    expect(find.text('Batalkan: Pesanan SHP-1 diterima'), findsOneWidget);
    expect(find.text('Setujui'), findsOneWidget);
  });

  testWidgets('batas waktu lewat → tanpa tombol "Batalkan"', (tester) async {
    final fakes = Fakes();
    fakes.chat.replies.add(reply([
      agentCard('auto_action', {'summary': 'Lama', 'auditLogId': 'log-1', 'canUndo': true, 'undoableUntil': '2026-01-01T00:00:00.000Z'}),
    ]));
    await pumpRouted(tester, fakes);
    await ask(tester, 'halo');
    expect(find.text('Lama'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
  });

  testWidgets('riwayat: "Batalkan" pindah ke chat dan meminta pembatalan', (tester) async {
    final fakes = Fakes();
    fakes.activity.pages['actions'] = ActivityPage(nextCursor: null, items: [
      ActivityItem(id: 'log-7', byAgent: true, decision: ActivityDecision.autoByRule, summary: 'Stok jadi 3', marketplaces: const [], createdAt: DateTime.now(), canUndo: true),
      ActivityItem(id: 'log-8', byAgent: false, decision: ActivityDecision.approvedBySeller, summary: 'Harga diubah', marketplaces: const [], createdAt: DateTime.now()),
    ]);
    await pumpRouted(tester, fakes, at: AppRoutes.activityLog);
    expect(find.text('Batalkan'), findsOneWidget);
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(fakes.chat.undoCalls, ['log-7']);
    expect(find.text('Batalkan: Stok jadi 3'), findsOneWidget);
  });

  testWidgets('"Ubah" di chat: validasi batas lalu kartu ikut berubah', (tester) async {
    final fakes = Fakes();
    fakes.chat.replies.add(reply([agentCard('approval', editableApproval())], waitingApproval: true));
    fakes.approvals.editResult = approvalCardFromJson(editableApproval(price: 220000, idKey: 'id'), idKey: 'id');
    await pumpRouted(tester, fakes);
    await ask(tester, 'naikkan harga');
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    final input = find.descendant(of: find.byType(FDialog), matching: find.byType(EditableText));
    await tester.enterText(input, '500');
    await tester.pumpAndSettle();
    expect(find.text('Minimal Rp1.000.'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(fakes.approvals.editCalls, isEmpty);
    await tester.enterText(input, '220000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(fakes.approvals.editCalls.single.$1, 'apr-9');
    expect(fakes.approvals.editCalls.single.$2, {'price': 220000});
    expect(find.text('Ubah harga jadi 220000'), findsOneWidget);
    expect(fakes.approvals.approveCalls, isEmpty);
  });

  testWidgets('layar Persetujuan: "Ubah" hanya bila ada yang bisa diubah', (tester) async {
    final fakes = Fakes();
    fakes.approvals.pendingList = [
      approvalCardFromJson(editableApproval(), idKey: 'approvalId'),
      approvalCardFromJson(approvalPayload(), idKey: 'approvalId'),
    ];
    await pumpRouted(tester, fakes, at: AppRoutes.approvals);
    expect(find.text('Setujui'), findsNWidgets(2));
    expect(find.text('Ubah'), findsOneWidget);
  });

  testWidgets('daftar pesanan baru: "Proses" → pertanyaan stok, tidak ganda', (tester) async {
    final fakes = Fakes();
    final order = {
      ...orderCreatedPayload['order'] as Map<String, dynamic>,
      'totalAmount': 420000,
      'storeName': 'TenunMamaRia',
      'items': [
        {'productName': 'Selendang', 'quantity': 2, 'recordedStock': 3},
        {'productName': 'Kopi', 'quantity': 1, 'recordedStock': 9},
      ],
    };
    fakes.chat.replies.add(reply([agentCard('order_list', {'status': 'NEW', 'orders': [order]})]));
    await pumpRouted(tester, fakes);
    await ask(tester, 'ada pesanan baru?');
    await tester.tap(find.text('Proses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proses'));
    await tester.pumpAndSettle();
    expect(find.text('Barangnya ada?'), findsOneWidget);
    expect(find.text('2× Selendang + 1 barang lain'), findsOneWidget);
    await tester.tap(find.text('Ada'));
    await tester.pumpAndSettle();
    expect(fakes.chat.stockAnswers.single.orderId, 'ord-412');
  });

  testWidgets('avatar → Pengaturan; sakelar peringatan tersimpan', (tester) async {
    final fakes = Fakes();
    fakes.alerts.muted.add(ProactiveAlertKind.lowStock);
    await pumpRouted(tester, fakes);
    await tester.tap(find.byTooltip('Akun Mama Ria'));
    await tester.pumpAndSettle();
    expect(find.text('Peringatan'), findsOneWidget);
    await tester.tap(find.text('Stok menipis'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batas kirim'));
    await tester.pumpAndSettle();
    expect(fakes.alerts.calls.where((c) => c.contains('mute')), ['unmute:LOW_STOCK', 'mute:SHIPPING_DEADLINE:forever']);
  });

  testWidgets('drawer: semua percakapan bisa dibuka, ada Draf produk', (tester) async {
    final fakes = Fakes();
    fakes.chat.conversationList = [for (var i = 1; i <= 12; i++) ConversationSummary(id: 'c$i', title: 'Obrolan $i')];
    await pumpRouted(tester, fakes);
    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    // Menu hanya 10 percakapan terakhir; sisanya lewat kolom cari.
    expect(find.text('Obrolan 12'), findsNothing);
    await tester.enterText(find.descendant(of: find.byType(Drawer), matching: find.byType(TextField)), 'lan 12');
    await tester.pumpAndSettle();
    expect(find.text('Obrolan 12'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Draf produk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outer Tenun Modern'));
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsWidgets);
  });

  testWidgets('aturan bisa diubah, isian lama sudah terisi', (tester) async {
    final fakes = Fakes();
    await pumpRouted(tester, fakes, at: AppRoutes.storeRules);
    await tester.tap(find.byTooltip('Pilihan aturan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah aturan'));
    await tester.pumpAndSettle();
    expect(find.text('Tenun'), findsOneWidget);
    await tester.enterText(find.widgetWithText(FTextField, '200000'), '250000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, ['params:r-min:{minPrice: 250000, category: Tenun}']);
  });
}
