import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/features/approvals/presentation/approvals_screen.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';
import 'package:ikatara/features/dashboard/presentation/dashboard_screen.dart';
import 'package:ikatara/features/settings/presentation/settings_screen.dart';

import 'fakes.dart';

/// Aplikasi lengkap dengan router asli (sesi demo dari fakes).
Future<Fakes> pumpRouterApp(WidgetTester tester, {Fakes? fakes}) async {
  tester.view.physicalSize = const Size(390 * 3, 1700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final f = fakes ?? Fakes();
  final container = ProviderContainer(overrides: f.overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      builder: ikateraAppBuilder,
      theme: AppTheme.light(),
      routerConfig: container.read(routerProvider),
    ),
  ));
  await tester.pumpAndSettle();
  return f;
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Buka menu'));
  await tester.pumpAndSettle();
}

/// Item menu di dalam drawer (judul AppBar bisa bernama sama).
Finder drawerItem(String label) => find.descendant(of: find.byType(Drawer), matching: find.text(label));

void main() {
  testWidgets('layar menu memakai ☰, berpindah menu tidak menumpuk, kembali Android → chat', (tester) async {
    await pumpRouterApp(tester);
    expect(find.byType(ChatScreen), findsOneWidget);

    // Di chat tidak ada menu "Chat".
    await openMenu(tester);
    expect(drawerItem('Chat'), findsNothing);
    await tester.tap(drawerItem('Ringkasan'));
    await tester.pumpAndSettle();

    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byTooltip('Buka menu'), findsOneWidget);

    // Dari layar menu ke layar menu lain: Ringkasan diganti, bukan ditumpuk.
    await openMenu(tester);
    expect(drawerItem('Chat'), findsOneWidget);
    await tester.tap(drawerItem('Persetujuan'));
    await tester.pumpAndSettle();
    expect(find.byType(ApprovalsScreen), findsOneWidget);
    expect(find.byType(DashboardScreen, skipOffstage: false), findsNothing);

    // Tombol kembali Android langsung ke chat.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(ApprovalsScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('menu "Chat" dan "Percakapan baru" dari layar menu kembali ke chat', (tester) async {
    await pumpRouterApp(tester);
    await openMenu(tester);
    await tester.tap(drawerItem('Ringkasan'));
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(drawerItem('Chat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(DashboardScreen, skipOffstage: false), findsNothing);

    await openMenu(tester);
    await tester.tap(drawerItem('Persetujuan'));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.byTooltip('Percakapan baru')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(ApprovalsScreen, skipOffstage: false), findsNothing);
  });

  group('cari percakapan di drawer', () {
    Fakes withConversations() => Fakes()
      ..chat.conversationsValue = [
        ConversationSummary(id: 'c1', title: 'Omzet Shopee bulan ini', updatedAt: DateTime(2026, 12, 20)),
        ConversationSummary(id: 'c2', title: 'Cek stok Selendang', updatedAt: DateTime(2026, 12, 18)),
        const ConversationSummary(id: 'c3', title: 'Tren pasar Desember'),
      ];

    Finder searchField() => find.descendant(of: find.byType(Drawer), matching: find.byType(TextField));

    testWidgets('menyaring judul (tanpa beda huruf besar/kecil), kosong → arahan, hapus → menu kembali', (tester) async {
      await pumpRouterApp(tester, fakes: withConversations());
      await openMenu(tester);
      expect(searchField(), findsOneWidget);

      await tester.enterText(searchField(), 'STOK');
      await tester.pumpAndSettle();
      expect(drawerItem('Cek stok Selendang'), findsOneWidget);
      expect(drawerItem('18 Des'), findsOneWidget);
      expect(drawerItem('Omzet Shopee bulan ini'), findsNothing);
      expect(drawerItem('Ringkasan'), findsNothing);

      await tester.enterText(searchField(), 'kopi');
      await tester.pumpAndSettle();
      expect(drawerItem('Percakapan tidak ditemukan'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(drawerItem('Ringkasan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hasil diketuk dari layar menu → percakapan dibuka di chat', (tester) async {
      final fakes = await pumpRouterApp(tester, fakes: withConversations());
      await openMenu(tester);
      await tester.tap(drawerItem('Ringkasan'));
      await tester.pumpAndSettle();

      await openMenu(tester);
      await tester.enterText(searchField(), 'tren');
      await tester.pumpAndSettle();
      await tester.tap(drawerItem('Tren pasar Desember'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.byType(DashboardScreen, skipOffstage: false), findsNothing);
      expect(fakes.chat.openedConversations, ['c3']);
    });

    testWidgets('⚙ di baris bawah membuka Pengaturan', (tester) async {
      await pumpRouterApp(tester);
      await openMenu(tester);
      await tester.tap(find.descendant(of: find.byType(Drawer), matching: find.byTooltip('Pengaturan')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
