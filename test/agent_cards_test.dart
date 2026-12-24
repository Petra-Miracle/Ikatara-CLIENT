import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/charts/charts.dart';
import 'package:ikatara/features/chat/data/fixtures.dart';
import 'package:ikatara/features/chat/presentation/widgets/cards/card_renderer.dart';

import 'helpers.dart';

void main() {
  for (final dark in [false, true]) {
    for (final card in DemoFixtures.allCards()) {
      testWidgets('${card.runtimeType} tampil tanpa error (${dark ? 'gelap' : 'terang'}, layar 360dp)', (tester) async {
        tester.view.physicalSize = const Size(360 * 3, 1600 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(wrap(AgentCardView(card: card), dark: dark));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('cardType tidak dikenal → teks biasa, tidak crash', (tester) async {
    await tester.pumpWidget(wrap(const AgentCardView(card: DemoFixtures.unknown)));
    expect(tester.takeException(), isNull);
    expect(find.text(DemoFixtures.unknown.fallbackText), findsOneWidget);
  });

  testWidgets('kartu data simulasi berlabel "Mode simulasi"', (tester) async {
    await tester.pumpWidget(wrap(AgentCardView(card: DemoFixtures.salesSummary)));
    expect(find.text('Mode simulasi'), findsOneWidget);
    expect(find.text('Rp5.880.000'), findsOneWidget);
    expect(find.textContaining('+14%'), findsOneWidget);
  });

  testWidgets('kartu prediksi: "Perkiraan", dasar hitungan, dan status terlambat', (tester) async {
    await tester.pumpWidget(wrap(AgentCardView(card: DemoFixtures.forecast)));
    // Wajib terlihat tanpa membuka rincian: label perkiraan + dasar hitungan.
    expect(find.text('Perkiraan'), findsOneWidget);
    expect(find.text('Habis ±10 hari lagi'), findsOneWidget);
    expect(find.textContaining('Dasar: rata-rata 14 hari terakhir'), findsOneWidget);
    expect(find.textContaining('Terlambat 14 hari'), findsOneWidget);
    expect(find.byType(IkForecastChart), findsNothing);
    await tester.tap(find.text('Rincian'));
    await tester.pumpAndSettle();
    expect(find.byType(IkForecastChart), findsOneWidget);
    expect(find.textContaining('12 selendang'), findsOneWidget);
  });

  testWidgets('kartu tren: sumber + tanggal muncul lewat ikon info', (tester) async {
    await tester.pumpWidget(wrap(AgentCardView(card: DemoFixtures.trends)));
    final source = find.textContaining('Sumber: Observasi tim (sintetis) · Dicek: 8 Des 2026');
    expect(source, findsNothing);
    await tester.tap(find.byTooltip('Lihat sumber data').first);
    await tester.pump();
    expect(source, findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan sumber data'));
    await tester.pump();
    expect(source, findsNothing);
  });

  testWidgets('aksi otomatis berlabel + tombol Batalkan', (tester) async {
    var undone = 0;
    await tester.pumpWidget(wrap(AgentCardView(card: DemoFixtures.autoAction, actions: CardActions(onUndo: (_) => undone++))));
    expect(find.text('Otomatis sesuai aturanmu'), findsOneWidget);
    await tester.tap(find.text('Batalkan'));
    await tester.pump(const Duration(milliseconds: 200)); // timer tekan FTappable
    expect(undone, 1);
  });

  testWidgets('draf produk berlabel konten AI', (tester) async {
    await tester.pumpWidget(wrap(const AgentCardView(card: DemoFixtures.listingDraft)));
    expect(find.text('Dibuat dengan bantuan AI'), findsOneWidget);
  });

  testWidgets('semua teks di kartu ≥14sp', (tester) async {
    for (final card in DemoFixtures.allCards()) {
      await tester.pumpWidget(wrap(AgentCardView(card: card)));
      // RichText berisi gaya efektif (sudah digabung dengan DefaultTextStyle/tema).
      for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
        rich.text.visitChildren((span) {
          final size = span.style?.fontSize ?? rich.text.style?.fontSize;
          expect(size, greaterThanOrEqualTo(14), reason: '${card.runtimeType}: "${rich.text.toPlainText()}"');
          return true;
        });
      }
    }
  });
}
