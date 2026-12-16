import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/utils/format.dart';
import 'package:ikatara/core/widgets/charts/charts.dart';
import 'package:ikatara/core/widgets/ik_layout.dart';
import 'package:ikatara/features/help/presentation/help_screen.dart';

import 'helpers.dart';
import 'polish_test.dart' show pumpApp;

void main() {
  testWidgets('daftar panjang: tampil sebagian, sisanya lewat "Lihat N lainnya"', (tester) async {
    await tester.pumpWidget(wrap(IkLimitedList(limit: 2, children: [for (var i = 1; i <= 5; i++) Text('baris $i')])));
    expect(find.text('baris 3'), findsNothing);
    await tester.tap(find.text('Lihat 3 lainnya'));
    await tester.pumpAndSettle();
    expect(find.text('baris 5'), findsOneWidget);
    expect(find.text('Sembunyikan'), findsOneWidget);
  });

  testWidgets('segmen: ketuk memanggil onSelect, tinggi ≥48dp', (tester) async {
    bool? picked;
    await tester.pumpWidget(wrap(IkSegmented<bool>(options: const [(false, 'Harian'), (true, 'Bulanan')], selected: false, onSelect: (v) => picked = v)));
    expect(tester.getSize(find.byType(AnimatedContainer).first).height, greaterThanOrEqualTo(48));
    await tester.tap(find.text('Bulanan'));
    expect(picked, isTrue);
  });

  testWidgets('porsi & terlaris tidak meluap di 360dp dengan huruf besar', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(wrap(const Column(children: [
      IkMarketplaceShareChart(slices: [
        IkShareSlice(marketplace: Marketplace.shopee, value: 8299000, sharePct: 37.1, changePct: -28.1),
        IkShareSlice(marketplace: Marketplace.tiktokShop, value: 0),
      ]),
      IkTopProductsBar(items: [IkBarItem(label: 'Kopi Manggarai Arabika 250 g', value: 20, valueLabel: '20 terjual')]),
    ])));
    expect(tester.takeException(), isNull);
    expect(find.text('−28,1%'), findsOneWidget);
    expect(find.text('20 terjual'), findsOneWidget);
  });

  testWidgets('Bantuan berisi contoh yang bisa dicoba', (tester) async {
    await pumpApp(tester, const HelpScreen());
    expect(find.text('Ada pesanan baru?'), findsOneWidget);
  });

  test('judul hari di riwayat', () {
    final now = DateTime(2026, 12, 17, 1);
    expect(formatRelativeDay(DateTime(2026, 12, 17), now: now), 'Hari ini');
    expect(formatRelativeDay(DateTime(2026, 12, 16, 23, 59), now: now), 'Kemarin');
    expect(formatRelativeDay(DateTime(2026, 12, 8), now: now), '8 Des');
    expect(formatClock(DateTime(2026, 12, 8, 9, 5)), '09.05');
  });
}
