import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/store_rules/application/store_rules_controller.dart';
import 'package:ikatara/features/store_rules/data/rules_repository.dart';
import 'package:ikatara/features/store_rules/presentation/store_rules_screen.dart';

import 'fakes.dart';

void main() {
  Future<(ProviderContainer, Fakes)> pump(WidgetTester tester, {bool dark = false}) async {
    tester.view.physicalSize = const Size(360 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final fakes = Fakes();
    final container = ProviderContainer(overrides: fakes.overrides);
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(builder: ikateraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const StoreRulesScreen()),
    ));
    await tester.pumpAndSettle();
    return (container, fakes);
  }

  testWidgets('menampilkan otonomi, peringatan HIGH, aturan aktif & usulan agen', (tester) async {
    await pump(tester);
    for (final l in AutonomyLevel.values) {
      expect(find.text(l.label), findsOneWidget);
    }
    expect(find.textContaining('selalu minta persetujuan + konfirmasi ganda'), findsOneWidget);
    expect(find.text('Harga tenun minimal Rp200.000'), findsOneWidget);
    expect(find.text('Usulan agen · aktifkan untuk menyetujui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mode gelap tanpa error', (tester) async {
    await pump(tester, dark: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pilih Seimbang → PUT /autonomy', (tester) async {
    final (container, fakes) = await pump(tester);
    await tester.tap(find.text('Seimbang'));
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, ['autonomy:BALANCED']);
    expect(container.read(storeRulesProvider).value!.autonomy, AutonomyLevel.balanced);
    expect(find.text('Tingkat otonomi: Seimbang'), findsOneWidget);
  });

  testWidgets('server menolak → pilihan dikembalikan + pesan', (tester) async {
    final (container, fakes) = await pump(tester);
    fakes.rules.failNext = const ApiException(code: 'NETWORK_ERROR', message: 'Tidak ada koneksi.');
    await tester.tap(find.text('Percaya penuh'));
    await tester.pumpAndSettle();
    expect(container.read(storeRulesProvider).value!.autonomy, AutonomyLevel.alwaysAsk);
    expect(find.text('Tidak ada koneksi.'), findsOneWidget);
  });

  testWidgets('aktifkan usulan agen → PATCH active:true, jadi disetujui', (tester) async {
    final (container, fakes) = await pump(tester);
    await tester.tap(find.byType(FSwitch).at(1));
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, ['active:r-auto:true']);
    final rule = container.read(storeRulesProvider).value!.rules.firstWhere((r) => r.id == 'r-auto');
    expect(rule.inEffect, isTrue);
    expect(find.text('Usulan agen · aktifkan untuk menyetujui'), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('sheet jenis aturan: 5 pilihan berikon tanpa error di 360dp (${dark ? 'gelap' : 'terang'})', (tester) async {
      await pump(tester, dark: dark);
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih jenis aturan'), findsOneWidget);
      for (final t in RuleType.values) {
        expect(find.widgetWithText(FTile, t.label), findsOneWidget);
        expect(
          find.descendant(of: find.widgetWithText(FTile, t.label), matching: find.byType(IkIconTile)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tambah harga minimum: Simpan nonaktif sampai harga diisi', (tester) async {
    final (_, fakes) = await pump(tester);
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FTile, 'Harga minimum'));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(IkButton, 'Simpan');
    expect(tester.widget<IkButton>(save).onPressed, isNull);
    await tester.enterText(find.widgetWithText(FTextField, 'Kategori (opsional)'), 'Kopi');
    await tester.enterText(find.widgetWithText(FTextField, 'Harga minimum'), '80000');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, ['create:MIN_PRICE:{minPrice: 80000, category: Kopi}']);
    expect(find.text('Aturan disimpan dan langsung berlaku.'), findsOneWidget);
  });

  testWidgets('hapus aturan perlu konfirmasi', (tester) async {
    final (_, fakes) = await pump(tester);
    await tester.tap(find.byTooltip('Pilihan aturan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus aturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, isEmpty);
    await tester.tap(find.byTooltip('Pilihan aturan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus aturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(IkButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(fakes.rules.calls, ['remove:r-min']);
    expect(find.text('Harga tenun minimal Rp200.000'), findsNothing);
  });

  group('kartu aturan dari backend', () {
    test('auto_action & rule_blocked', () {
      final auto = mapCard('auto_action', {
        'summary': 'Pesanan SHP-00413 diterima. Stok diperbarui di 3 toko.',
        'ruleLabel': 'pesanan ≤ 2 barang boleh diterima otomatis',
        'canUndo': false,
      }) as AutoActionCardData;
      expect(auto.text, 'Pesanan SHP-00413 diterima. Stok diperbarui di 3 toko.');
      expect(auto.ruleLabel, 'pesanan ≤ 2 barang boleh diterima otomatis');
      expect(auto.canUndo, isFalse);

      final blocked = mapCard('rule_blocked', {'ruleText': 'Aturanmu: harga tenun minimal Rp200.000.'}) as RuleBlockedCardData;
      expect(blocked.ruleText, 'Aturanmu: harga tenun minimal Rp200.000.');
    });

    test('langkah yang ditahan aturan', () {
      const steps = [ApiStep(index: 0, toolName: 'update_price', status: 'BLOCKED_BY_RULE', resultSummary: 'Aturanmu: ...')];
      expect(stepsSummary(steps, waitingApproval: false), 'Ditahan aturan tokomu');
    });
  });
}
