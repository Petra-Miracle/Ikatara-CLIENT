import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/application/chat_controller.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

import 'fakes.dart';

void main() {
  Future<(ProviderContainer, Fakes)> pump(WidgetTester tester, {bool dark = false}) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final fakes = Fakes();
    final container = ProviderContainer(overrides: fakes.overrides);
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(builder: ikataraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const ChatScreen()),
    ));
    await tester.pump();
    return (container, fakes);
  }

  final chatList = find.descendant(of: find.byKey(ChatScreen.listKey), matching: find.byType(Scrollable)).first;

  testWidgets('layar awal: sapaan dengan nama akun, 4 chip saran, input, tanpa bottom nav', (tester) async {
    await pump(tester);
    expect(find.text('Halo, Mama Ria'), findsOneWidget);
    for (final s in ['Omzet bulan ini', 'Pesanan baru', 'Produk terlaris', 'Lagi tren apa?']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('Tanya Ikatara...'), findsOneWidget);
    expect(find.textContaining('bisa keliru'), findsNothing);
    expect(find.text('MR'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('tombol "+": menu mengambang di atas kolom ketik, pilih item → menu tertutup', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Lainnya'));
    await tester.pumpAndSettle();
    for (final label in ['Unggah laporan penjualan', 'Perintah /ikatara', 'Picu pesanan simulasi']) {
      expect(find.text(label), findsOneWidget);
    }
    // Menu berada di atas kolom ketik, rata kiri dengan tombol "+".
    final menuBottom = tester.getBottomLeft(find.text('Picu pesanan simulasi')).dy;
    expect(menuBottom, lessThan(tester.getTopLeft(find.byType(TextField)).dy));
    expect(tester.getTopLeft(find.text('Unggah laporan penjualan')).dx,
        lessThan(tester.getCenter(find.byType(TextField)).dx));

    await tester.tap(find.text('Perintah /ikatara'));
    await tester.pumpAndSettle();
    expect(find.text('Picu pesanan simulasi'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '/ikatara@');

    // Ketuk di luar menu → tertutup tanpa aksi.
    await tester.tap(find.byTooltip('Lainnya'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 200));
    await tester.pumpAndSettle();
    expect(find.text('Unggah laporan penjualan'), findsNothing);
  });

  testWidgets('mode gelap tampil tanpa error', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chip saran → POST /chat → kartu omzet + timeline langkah dari backend', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies.add(reply(
      [agentCard('sales_summary', salesSummaryPayload, text: 'Omzet Desember naik 14%.')],
      steps: const [ApiStep(index: 0, toolName: 'get_sales_summary', status: 'SUCCESS', resultSummary: 'Omzet dihitung.')],
    ));
    await tester.tap(find.text('Omzet bulan ini'));
    await tester.pumpAndSettle();

    expect(fakes.chat.sent, ['Berapa omzet bulan ini?']);
    final state = container.read(chatControllerProvider);
    expect(state.conversationId, 'c1');
    expect(state.messages.first.text, 'Berapa omzet bulan ini?');
    await tester.scrollUntilVisible(find.text('Rp5.880.000'), 200, scrollable: chatList);
    expect(find.text('Rp5.880.000'), findsOneWidget);
    expect(find.textContaining('+14%'), findsOneWidget);
    expect(find.text('Dibanding 1–10 November 2026'), findsOneWidget);
    expect(find.text('1 langkah selesai'), findsOneWidget);
    expect(find.text('Halo, Mama Ria'), findsNothing);
  });

  testWidgets('pesanan masuk → Ada → usulan terima + stok 3 marketplace → Setujui (kunci idempotensi) → hasil', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies.add(reply(
      [agentCard('approval', approvalPayload(withStock: true), text: 'Oke. Ini usulan saya.')],
      steps: const [
        ApiStep(index: 0, toolName: 'ask_seller_stock_confirmation', status: 'SUCCESS', resultSummary: 'Penjual: barang ada.'),
        ApiStep(index: 1, toolName: 'accept_order', status: 'WAITING_APPROVAL'),
      ],
      waitingApproval: true,
    ));

    await container.read(chatControllerProvider.notifier).simulateIncomingOrder();
    // Event SSE untuk pesanan yang sama tidak memunculkan notifikasi ganda.
    container.read(chatControllerProvider.notifier).addOrderAlert(orderCreatedPayload);
    await tester.pumpAndSettle();
    expect(container.read(chatControllerProvider).messages.where((m) => m.isProactive), hasLength(1));

    await tester.scrollUntilVisible(find.text('Ada sebagian'), 200, scrollable: chatList);
    expect(find.textContaining('Stok tercatat 3'), findsWidgets);
    await tester.tap(find.widgetWithText(IkButton, 'Ada'));
    await tester.pumpAndSettle();
    // Lewat endpoint jawaban stok, bukan pesan bebas ke agen.
    expect(fakes.chat.sent, isEmpty);
    expect(fakes.chat.stockAnswers.single.orderId, 'ord-412');
    expect(fakes.chat.stockAnswers.single.answer, StockAnswer.available);
    final question = container.read(chatControllerProvider).messages.expand((m) => m.cards).whereType<StockQuestionCardData>().single;
    expect(question.answer, StockAnswer.available);
    expect(find.text('Menunggu persetujuanmu'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Setujui'), 200, scrollable: chatList);
    expect(find.text('Terima pesanan SHP-00412'), findsOneWidget);
    expect(find.textContaining('Stok jadi 1 di 3 toko'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(fakes.approvals.approveCalls, hasLength(1));
    expect(fakes.approvals.approveCalls.single.id, 'apr-1');
    expect(fakes.approvals.approveCalls.single.key, hasLength(32));
    expect(fakes.approvals.approveCalls.single.confirmed, isFalse);
    await tester.scrollUntilVisible(find.text('Pesanan SHP-00412 diterima.'), 200, scrollable: chatList);
    expect(find.text('Disetujui'), findsOneWidget);
  });

  testWidgets('Ada sebagian → dialog jumlah → dikirim dengan available', (tester) async {
    final (container, fakes) = await pump(tester);
    await container.read(chatControllerProvider.notifier).simulateIncomingOrder();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ada sebagian'), 200, scrollable: chatList);
    await tester.tap(find.text('Ada sebagian'));
    await tester.pumpAndSettle();

    expect(find.text('Ada berapa yang siap?'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // awal: pesanan − 1
    expect(find.textContaining('agen akan usulkan tolak'), findsOneWidget);
    await tester.tap(find.byTooltip('Tambah'));
    await tester.tap(find.byTooltip('Tambah'));
    await tester.pump();
    expect(find.textContaining('sisa stok 1'), findsOneWidget);
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();

    expect(fakes.chat.stockAnswers.single.answer, StockAnswer.partial);
    expect(fakes.chat.stockAnswers.single.available, 3);
    expect(container.read(chatControllerProvider).messages.where((m) => m.role == ChatRole.seller).single.text, 'Ada 3');
  });

  testWidgets('Ada sebagian → Batal: tidak ada yang dikirim, pertanyaan tetap terbuka', (tester) async {
    final (container, fakes) = await pump(tester);
    await container.read(chatControllerProvider.notifier).simulateIncomingOrder();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ada sebagian'), 200, scrollable: chatList);
    await tester.tap(find.text('Ada sebagian'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(fakes.chat.stockAnswers, isEmpty);
    expect(find.text('Ada sebagian'), findsOneWidget);
  });

  testWidgets('server minta jumlah fisik (STOCK_COUNT_REQUIRED) → pertanyaan dibuka lagi', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies.add(const ApiException(
      code: 'STOCK_COUNT_REQUIRED',
      message: 'Stok Selendang Tenun Sumba tercatat 1, kurang dari pesanan (2). Berapa barang yang benar-benar ada?',
      statusCode: 409,
    ));
    await container.read(chatControllerProvider.notifier).simulateIncomingOrder();
    await tester.pumpAndSettle();
    final card = container.read(chatControllerProvider).messages.expand((m) => m.cards).whereType<StockQuestionCardData>().single;
    await container.read(chatControllerProvider.notifier).answerStock(card, StockAnswer.available);
    await tester.pumpAndSettle();

    final reopened = container.read(chatControllerProvider).messages.expand((m) => m.cards).whereType<StockQuestionCardData>().single;
    expect(reopened.answer, isNull);
    expect(find.textContaining('Ketuk "Ada sebagian" lalu isi jumlahnya.'), findsOneWidget);
  });

  testWidgets('HIGH: Setujui → dialog konfirmasi kedua → dikirim dengan confirmed: true', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies.add(reply([agentCard('approval', approvalPayload(riskLevel: 'HIGH', toolName: 'reject_or_cancel_order'))]));
    await container.read(chatControllerProvider.notifier).send('tolak pesanan SHP-00412');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Setujui'), 200, scrollable: chatList);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(fakes.approvals.approveCalls, isEmpty); // dialog kedua dulu
    await tester.tap(find.text('Ya, lanjutkan'));
    await tester.pumpAndSettle();
    expect(fakes.approvals.approveCalls.single.confirmed, isTrue);
  });

  testWidgets('agen gagal → pesan ramah + "Coba lagi" mengirim ulang tanpa pesan penjual ganda', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies
      ..add(const ApiException(code: 'AGENT_FAILED', message: 'Asisten sedang tidak bisa menjawab.', statusCode: 502))
      ..add(reply([agentText('Sudah bisa lagi.')]));
    await container.read(chatControllerProvider.notifier).send('omzet shopee');
    await tester.pumpAndSettle();

    expect(find.text('Asisten sedang tidak bisa menjawab.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(fakes.chat.sent, ['omzet shopee', 'omzet shopee']);
    final messages = container.read(chatControllerProvider).messages;
    expect(messages.where((m) => m.role == ChatRole.seller), hasLength(1));
    expect(messages.last.text, 'Sudah bisa lagi.');
    expect(messages.any((m) => m.failed), isFalse);
  });

  testWidgets('kartu pilihan → ketuk mengirim perintah', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.chat.replies.add(reply([
      agentCard('choice', {
        'question': 'Toko yang mana?',
        'options': [
          {'label': 'TenunMamaRia', 'command': '/ikatara@shopee/TenunMamaRia'},
        ],
      }),
    ]));
    await container.read(chatControllerProvider.notifier).send('/ikatara@shopee/tenun');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(IkButton, 'TenunMamaRia'));
    await tester.pumpAndSettle();
    expect(fakes.chat.sent.last, '/ikatara@shopee/TenunMamaRia');
  });

  testWidgets('autocomplete muncul saat mengetik /ikatara@', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '/ikatara@sho');
    await tester.pump();
    expect(find.widgetWithText(ActionChip, '/ikatara@shopee'), findsOneWidget);
  });

  testWidgets('teks yang diketik tetap tersimpan di provider', (tester) async {
    final (container, _) = await pump(tester);
    await tester.enterText(find.byType(TextField), 'stok selendang');
    expect(container.read(chatDraftProvider), 'stok selendang');
  });

  testWidgets('banner offline tampil saat offline', (tester) async {
    final (container, _) = await pump(tester);
    container.read(offlineProvider.notifier).set(true);
    await tester.pump();
    expect(find.textContaining('Sedang offline'), findsOneWidget);
  });

  testWidgets('keluar → percakapan dikosongkan', (tester) async {
    final (container, _) = await pump(tester);
    await container.read(chatControllerProvider.notifier).send('halo');
    await tester.pumpAndSettle();
    expect(container.read(chatControllerProvider).messages, isNotEmpty);
    await container.read(sessionProvider.notifier).logout();
    await tester.pump();
    expect(container.read(chatControllerProvider).messages, isEmpty);
  });
}
