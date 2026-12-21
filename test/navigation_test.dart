import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/features/approvals/presentation/approvals_screen.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';
import 'package:ikatara/features/dashboard/presentation/dashboard_screen.dart';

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
    await tester.tap(drawerItem('Percakapan baru'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(ApprovalsScreen, skipOffstage: false), findsNothing);
  });
}
