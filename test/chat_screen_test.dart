import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/features/chat/application/chat_controller.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

void main() {
  Future<ProviderContainer> pump(WidgetTester tester, {bool dark = false}) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: dark ? AppTheme.dark() : AppTheme.light(), home: const ChatScreen()),
    ));
    await tester.pump();
    return container;
  }

  testWidgets('layar awal: sapaan, 4 kartu saran, input, disclaimer, tanpa bottom nav', (tester) async {
    await pump(tester);
    expect(find.text('Halo, Mama Ria'), findsOneWidget);
    for (final s in ['Omzet bulan ini', 'Ada pesanan baru?', 'Produk terlaris', 'Lagi tren apa?']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('Tanya Ikatera atau ketik /ikatera...'), findsOneWidget);
    expect(find.text('Ikatera bisa keliru. Aksi ke tokomu selalu menunggu persetujuanmu.'), findsOneWidget);
    expect(find.text('Semua toko'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('mode gelap tampil tanpa error', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
  });

  final chatList = find.descendant(of: find.byKey(ChatScreen.listKey), matching: find.byType(Scrollable)).first;

  testWidgets('kartu saran → pesan penjual + jawaban agen berkartu', (tester) async {
    final container = await pump(tester);
    await tester.tap(find.text('Omzet bulan ini'));
    await tester.pumpAndSettle();
    final messages = container.read(chatControllerProvider).messages;
    expect(messages.first.text, 'Berapa omzet bulan ini?');
    await tester.scrollUntilVisible(find.text('Rp5.880.000'), -200, scrollable: chatList);
    expect(find.text('Rp5.880.000'), findsOneWidget);
    expect(find.text('Halo, Mama Ria'), findsNothing);
  });

  testWidgets('alur pesanan: Ada → kartu persetujuan → Setujui → selesai', (tester) async {
    final container = await pump(tester);
    container.read(chatControllerProvider.notifier).simulateIncomingOrder();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Ada sebagian'), 200, scrollable: chatList);
    await tester.tap(find.widgetWithText(FilledButton, 'Ada'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Setujui'), 200, scrollable: chatList);
    expect(find.text('Terima pesanan & samakan stok'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Disetujui'), 200, scrollable: chatList);
    expect(find.text('Disetujui'), findsOneWidget);
  });

  testWidgets('autocomplete muncul saat mengetik /ikatera@', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '/ikatera@sho');
    await tester.pump();
    expect(find.widgetWithText(ActionChip, '/ikatera@shopee'), findsOneWidget);
  });

  testWidgets('teks yang diketik tetap tersimpan di provider', (tester) async {
    final container = await pump(tester);
    await tester.enterText(find.byType(TextField), 'stok selendang');
    expect(container.read(chatDraftProvider), 'stok selendang');
  });

  testWidgets('banner offline tampil saat offline', (tester) async {
    final container = await pump(tester);
    container.read(offlineProvider.notifier).set(true);
    await tester.pump();
    expect(find.text('Sedang offline. Pesanmu tetap tersimpan.'), findsOneWidget);
  });
}
