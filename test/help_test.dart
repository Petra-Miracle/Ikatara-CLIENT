import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/widgets/risk_badge.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/application/chat_controller.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';
import 'package:ikatara/features/help/presentation/help_screen.dart';
import 'package:ikatara/features/store_rules/presentation/store_rules_screen.dart';

import 'fakes.dart';
import 'navigation_test.dart' show drawerItem, openMenu, pumpRouterApp;

void main() {
  for (final dark in [false, true]) {
    testWidgets('semua bagian panduan tampil tanpa error (360dp ${dark ? 'gelap' : 'terang'})', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(builder: ikataraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const HelpScreen()),
      ));
      await tester.pumpAndSettle();

      for (final title in ['Perintah cepat', 'Atau tanya biasa', 'Kenapa ada persetujuan?', 'Arti label']) {
        expect(find.text(title), findsOneWidget);
      }
      for (final (cmd, meaning) in HelpScreen.commands) {
        expect(find.text(cmd), findsOneWidget);
        expect(find.text(meaning), findsOneWidget);
      }
      for (final q in HelpScreen.questions) {
        expect(find.text(q), findsOneWidget);
      }
      expect(find.byType(RiskBadge), findsNWidgets(3));
      for (final label in ['Mode simulasi', 'Data impor · tanggal unggah', 'Dibuat dengan bantuan AI', 'Perkiraan']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Ikatara bisa keliru. Aksi ke tokomu selalu menunggu persetujuanmu.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  Future<Fakes> openHelp(WidgetTester tester) async {
    final fakes = await pumpRouterApp(tester);
    await openMenu(tester);
    await tester.tap(drawerItem('Bantuan'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsOneWidget);
    return fakes;
  }

  testWidgets('contoh diketuk → pindah ke chat, kolom chat terisi, tidak dikirim', (tester) async {
    final fakes = await openHelp(tester);
    await tester.tap(find.text('/ikatara@shopee'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(HelpScreen, skipOffstage: false), findsNothing);
    final context = tester.element(find.byType(ChatScreen));
    expect(ProviderScope.containerOf(context).read(chatDraftProvider), '/ikatara@shopee');
    expect(find.widgetWithText(TextField, '/ikatara@shopee'), findsOneWidget);
    expect(fakes.chat.sent, isEmpty);
  });

  testWidgets('"Buka Aturan toko" membuka Aturan toko', (tester) async {
    await openHelp(tester);
    final button = find.text('Buka Aturan toko');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(StoreRulesScreen), findsOneWidget);
  });
}
