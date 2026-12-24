import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

import 'fakes.dart';

/// Payload kartu `trends` persis seperti backend (find_trend_gaps).
const trendsPayload = <String, dynamic>{
  'isSimulated': true,
  'items': [
    {
      'trendId': 't1',
      'title': 'Tas anyaman mini',
      'category': 'Anyaman',
      'marketplace': 'SHOPEE',
      'indicator': 'Penjualan kategori naik 40% · skor tren 86/100 · periode Nov 2026',
      'reason': 'Kamu sudah menjual 1 produk anyaman, jadi bahan dan keahliannya sudah ada.',
      'sourceLabel': 'Observasi tim (sintetis)',
      'sourceUrl': null,
      'checkedAt': '2026-12-08T00:00:00.000Z',
      'isSynthetic': true,
    },
    // Tanpa sumber → tidak boleh tampil (tren wajib bersumber).
    {'title': 'Tren tanpa sumber', 'indicator': 'naik', 'reason': '-', 'checkedAt': '2026-12-08T00:00:00.000Z'},
  ],
};

const approvalPayload = <String, dynamic>{
  'approvalId': 'ap-1',
  'toolName': 'publish_listing',
  'riskLevel': 'HIGH',
  'summary': 'Pasang Outer Tenun Modern ke Shopee, Tokopedia dengan harga Rp300.000 dan stok 4.',
  'impact': {
    'title': 'Outer Tenun Modern',
    'price': 300000,
    'stock': 4,
    'aiGenerated': true,
    'stores': [
      {'storeName': 'TenunMamaRia', 'marketplace': 'SHOPEE'},
      {'storeName': 'Tenun Mama Ria', 'marketplace': 'TOKOPEDIA'},
    ],
    'manualStores': [
      {'storeName': 'Mama Ria Impor', 'marketplace': 'TIKTOK_SHOP'},
    ],
    'consequence': 'Produk langsung tampil dan bisa dibeli pembeli di 2 toko.',
  },
  'affectedMarketplaces': ['SHOPEE', 'TOKOPEDIA'],
  'requiresDoubleConfirmation': true,
  'status': 'PENDING',
  'expiresAt': '2099-01-01T00:00:00.000Z',
};

void main() {
  group('mapper', () {
    test('trends: tren tanpa sumber/tanggal dibuang', () {
      final card = mapCard('trends', trendsPayload)! as TrendsCardData;
      expect(card.items, hasLength(1));
      expect(card.items.single.marketplace, Marketplace.shopee);
      expect(card.items.single.sourceLabel, 'Observasi tim (sintetis)');
      expect(card.isSimulated, isTrue);
      expect(mapCard('trends', {'items': <Object>[]}), isA<UnknownCardData>());
    });

    test('listing_draft: saran harga boleh kosong', () {
      final card = mapCard('listing_draft', {...draftJson, 'priceMin': null, 'priceMax': null})! as ListingDraftCardData;
      expect(card.draftId, 'd1');
      expect(card.priceMin, isNull);
      expect(card.aiGenerated, isTrue);
      expect(card.published, isFalse);
    });

    test('dampak publish_listing untuk konfirmasi ganda', () {
      final text = approvalImpactText('publish_listing', approvalPayload['impact'] as Map<String, dynamic>);
      expect(text.split('\n'), [
        'Produk langsung tampil dan bisa dibeli pembeli di 2 toko.',
        'Harga Rp300.000 · stok 4',
        'Dipasang di: TenunMamaRia (Shopee), Tenun Mama Ria (Tokopedia)',
        'Pasang manual (data impor): Mama Ria Impor (TikTok Shop)',
        'Deskripsi berlabel "Dibuat dengan bantuan AI".',
      ]);
    });
  });

  group('alur tren → draf → pasang', () {
    Future<Fakes> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 1800 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(builder: ikateraAppBuilder, theme: AppTheme.light(), home: const ChatScreen()),
      ));
      await tester.pumpAndSettle();
      return fakes;
    }

    Future<void> ask(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
    }

    Future<void> openDraft(WidgetTester tester, Fakes fakes) async {
      fakes.chat.replies.add(reply([agentCard('listing_draft', draftJson, text: 'Ini drafnya.')]));
      await ask(tester, 'Buatkan draf outer tenun');
      await tester.ensureVisible(find.text('Cek & pasang'));
      await tester.tap(find.text('Cek & pasang'));
      await tester.pumpAndSettle();
      expect(find.text('Draf produk'), findsOneWidget);
    }

    testWidgets('kartu tren: sumber + tanggal; "Buatkan draf produk" → pesan ke agen', (tester) async {
      final fakes = await pump(tester);
      fakes.chat.replies.add(reply([agentCard('trends', trendsPayload, text: 'Ini tren yang belum kamu jual.')]));
      await ask(tester, 'Lagi tren apa?');
      // Alasan panjang tidak dipotong.
      final reason = tester.widget<Text>(find.text((trendsPayload['items']! as List).cast<Map<String, dynamic>>().first['reason'] as String));
      expect(reason.maxLines, isNull);
      expect(reason.overflow, isNull);
      await tester.ensureVisible(find.byTooltip('Lihat sumber data'));
      await tester.tap(find.byTooltip('Lihat sumber data'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sumber: Observasi tim (sintetis) · Dicek:'), findsOneWidget);
      expect(find.text('Tren tanpa sumber'), findsNothing);
      await tester.ensureVisible(find.text('Buatkan draf produk'));
      await tester.tap(find.text('Buatkan draf produk'));
      await tester.pumpAndSettle();
      expect(fakes.chat.sent.last, 'Buatkan draf produk Tas anyaman mini');
    });

    testWidgets('draf: isi harga, stok, marketplace → usulan HIGH masuk chat', (tester) async {
      final fakes = await pump(tester);
      await openDraft(tester, fakes);

      expect(find.text('Dibuat dengan bantuan AI'), findsOneWidget);
      expect(find.textContaining('Saran Rp250.000–Rp450.000 (Observasi tim (sintetis))'), findsOneWidget);
      final publish = find.widgetWithText(IkButton, 'Pasang ke marketplace');
      expect(tester.widget<IkButton>(publish).onPressed, isNull);
      expect(find.text('Isi harga jual.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(FTextField, 'Harga jual (Rp)'), '300000');
      await tester.enterText(find.widgetWithText(FTextField, 'Stok awal'), '4');
      await tester.tap(find.text('Shopee'));
      await tester.pumpAndSettle();
      expect(tester.widget<IkButton>(publish).onPressed, isNotNull);

      fakes.chat.replies.add(reply([agentCard('approval', approvalPayload, text: 'Ini usulan pemasangannya.')], waitingApproval: true));
      await tester.ensureVisible(publish);
      await tester.tap(publish);
      await tester.pumpAndSettle();

      expect(fakes.drafts.updates.last, {
        'title': 'Outer Tenun Modern',
        'description': draftJson['description'],
        'price': 300000,
        'initialStock': 4,
        'targetMarketplaces': ['SHOPEE', 'TOKOPEDIA'],
      });
      expect(fakes.chat.publishCalls.single.marketplaces, [Marketplace.shopee, Marketplace.tokopedia]);
      // Kembali ke chat: pesan penjual + kartu persetujuan risiko tinggi.
      expect(find.text('Draf produk'), findsNothing);
      expect(find.text('Pasang draf ini ke Shopee, Tokopedia.'), findsOneWidget);
      expect(find.text(approvalPayload['summary'] as String), findsOneWidget);
      expect(find.text('Menunggu persetujuanmu.'), findsOneWidget);
    });

    testWidgets('server menolak (aturan/konflik) → pesan tampil, tetap di layar draf', (tester) async {
      final fakes = await pump(tester);
      fakes.drafts.current = {...draftJson, 'price': 300000, 'initialStock': 4};
      await openDraft(tester, fakes);
      fakes.chat.replies.add(const ApiException(code: 'CONFLICT', message: 'Outer Tenun Modern sudah dipasang di Tenun Mama Ria.'));
      await tester.ensureVisible(find.text('Pasang ke marketplace'));
      await tester.tap(find.text('Pasang ke marketplace'));
      await tester.pumpAndSettle();
      expect(find.text('Outer Tenun Modern sudah dipasang di Tenun Mama Ria.'), findsOneWidget);
      expect(find.text('Draf produk'), findsOneWidget);
    });

    testWidgets('buang draf dengan konfirmasi', (tester) async {
      final fakes = await pump(tester);
      await openDraft(tester, fakes);
      await tester.ensureVisible(find.text('Buang draf'));
      await tester.tap(find.text('Buang draf'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(IkButton, 'Buang'));
      await tester.pumpAndSettle();
      expect(fakes.drafts.discarded, ['d1']);
      expect(find.text('Draf produk'), findsNothing);
      expect(fakes.chat.publishCalls, isEmpty);
    });

    testWidgets('draf yang sudah dipasang hanya bisa dilihat', (tester) async {
      final fakes = await pump(tester);
      fakes.drafts.current = {...draftJson, 'status': 'PUBLISHED', 'price': 300000, 'initialStock': 4};
      await openDraft(tester, fakes);
      expect(find.text('Sudah dipasang.'), findsOneWidget);
      expect(find.text('Pasang ke marketplace'), findsNothing);
    });
  });
}
