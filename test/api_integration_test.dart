import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/core/realtime/sse_parser.dart';
import 'package:ikatara/core/risk_level.dart';
import 'package:ikatara/core/utils/format.dart';
import 'package:ikatara/features/approvals/application/approvals_controller.dart';
import 'package:ikatara/features/approvals/data/approvals_repository.dart';
import 'package:ikatara/features/auth/data/session.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';

import 'fakes.dart';

void main() {
  group('card mapper (kontrak docs/api.md)', () {
    test('sales_summary: angka apa adanya dari backend, rincian per marketplace', () {
      final card = mapCard('sales_summary', salesSummaryPayload) as SalesSummaryCardData;
      expect(card.revenue, 5880000);
      expect(card.previousRevenue, 5160000);
      expect(card.revenueChangePct, 14);
      expect(card.orderCount, 41);
      expect(card.basis, 'Dibanding 1–10 November 2026');
      expect(card.isSimulated, isTrue);
      expect(card.byMarketplace.map((m) => m.marketplace), [Marketplace.shopee, Marketplace.tiktokShop]);
      expect(card.byMarketplace.last.changePct, -32);
    });

    test('approval: dampak dari impact, risiko dari backend, kedaluwarsa', () {
      final card = mapCard('approval', approvalPayload()) as ApprovalCardData;
      expect(card.id, 'apr-1');
      expect(card.riskLevel, RiskLevel.medium);
      expect(card.impact, 'SHP-00412 · total Rp420.000\n2× Selendang Tenun Sumba (stok tercatat 3)');
      expect(card.state, ApprovalState.pending);

      final expired = mapCard('approval', {...approvalPayload(), 'expiresAt': '2020-01-01T00:00:00Z'}) as ApprovalCardData;
      expect(expired.state, ApprovalState.expired);
    });

    test('approval accept_order dengan penyamaan stok di 3 marketplace', () {
      final card = mapCard('approval', approvalPayload(withStock: true)) as ApprovalCardData;
      expect(
        card.impact,
        'SHP-00412 · total Rp420.000\n'
        '2× Selendang Tenun Sumba (stok tercatat 3)\n'
        'Stok disamakan di semua toko:\n'
        '• Shopee · TenunMamaRia: 3 → 1\n'
        '• Tokopedia · TenunMamaRia: 3 → 1\n'
        '• TikTok Shop · tenunmamaria: 2 → 1',
      );
      expect(card.affectedMarketplaces, [Marketplace.shopee, Marketplace.tokopedia, Marketplace.tiktokShop]);
      expect(
        approvalImpactText('reject_or_cancel_order', {
          'consequence': 'Pesanan dibatalkan.',
          'orderExternalId': 'SHP-1',
          'stockChanges': [
            {'storeName': 'Impor', 'marketplace': 'SHOPEE', 'from': 2, 'to': 0, 'manual': true},
          ],
        }),
        'Pesanan dibatalkan.\nSHP-1\nStok disamakan di semua toko:\n• Shopee · Impor: 2 → 0 (ubah sendiri, data impor)',
      );
    });

    test('jawaban stok: nilai API & teks gelembung', () {
      expect(StockAnswer.values.map((a) => a.apiValue), ['AVAILABLE', 'OUT_OF_STOCK', 'PARTIAL']);
      expect(stockAnswerText(StockAnswer.partial, 1), 'Ada 1');
      expect(stockAnswerText(StockAnswer.outOfStock, null), 'Habis');
    });

    test('approval update_price: harga lama → baru + persen dari server', () {
      expect(
        approvalImpactText('update_price', {'title': 'Selendang', 'storeName': 'TenunMamaRia', 'from': 210000, 'to': 150000, 'changePct': -28.6}),
        'Harga Selendang di TenunMamaRia: Rp210.000 → Rp150.000 (−28,6%)',
      );
    });

    test('risiko tidak dikenal dianggap HIGH (lebih aman)', () {
      expect(RiskLevel.tryFromApi('ANEH'), RiskLevel.high);
    });

    test('cardType tidak dikenal / payload rusak → kartu teks biasa, tidak crash', () {
      expect(mapCard('weekly_report', {}), isA<UnknownCardData>());
      expect(mapCard('sales_summary', 'bukan objek'), isA<SalesSummaryCardData>());
      expect(mapCard(null, null), isNull);
    });

    test('riwayat: kartu approval ditandai sesuai action_result sesudahnya', () {
      final messages = toChatMessages([
        agentCard('approval', approvalPayload(), id: 'm1'),
        agentCard('action_result', {'approvalId': 'apr-1', 'ok': true, 'summary': 'Pesanan SHP-00412 diterima.'}, id: 'm2'),
      ]);
      expect((messages.first.cards.single as ApprovalCardData).state, ApprovalState.approved);
    });

    test('order.created → notifikasi + pertanyaan stok', () {
      final message = orderAlertMessage(orderCreatedPayload, messageId: 'x')!;
      expect(message.isProactive, isTrue);
      final question = message.cards.whereType<StockQuestionCardData>().single;
      expect(question.orderNumber, 'SHP-00412');
      expect(question.quantity, 2);
      expect(question.recordedStock, 3);
      expect(question.buyerLabel, 'Budi, Surabaya');
      expect(orderAlertMessage({'order': {}}, messageId: 'y'), isNull);
    });

    test('langkah agen: nama awam, bukan nama tool', () {
      final views = stepViews(const [
        ApiStep(index: 1, toolName: 'accept_order', status: 'WAITING_APPROVAL'),
        ApiStep(index: 0, toolName: 'get_orders', status: 'SUCCESS'),
      ]);
      expect(views.map((v) => v.title), ['Mengecek pesanan', 'Menyiapkan penerimaan pesanan']);
      expect(stepsSummary(const [ApiStep(index: 0, toolName: 'x', status: 'SUCCESS')], waitingApproval: true), 'Menunggu persetujuanmu');
    });
  });

  group('format persen', () {
    test('desimal Indonesia & tanda minus', () {
      expect(formatPercentChange(50.5), '+50,5%');
      expect(formatPercentChange(-32), '−32%');
      expect(formatPercentChange(0), '0%');
      expect(formatPercentChange(null), isNull);
    });
  });

  group('SseParser', () {
    test('event utuh, komentar ping diabaikan, retry dibaca', () {
      final p = SseParser();
      final events = p.add('retry: 3000\n: terhubung\n\nid: 7\nevent: order.created\ndata: {"a":1}\n\n: ping\n\n');
      expect(p.retryMs, 3000);
      expect(events, hasLength(1));
      expect(events.single.id, '7');
      expect(events.single.event, 'order.created');
      expect(events.single.data, '{"a":1}');
    });

    test('potongan terpotong di tengah baris & CRLF', () {
      final p = SseParser();
      expect(p.add('id: 8\r\nevent: approval.cre'), isEmpty);
      expect(p.add('ated\r\ndata: {"b"'), isEmpty);
      final events = p.add(':2}\r\n\r\n');
      expect(events.single.event, 'approval.created');
      expect(events.single.data, '{"b":2}');
    });

    test('data multi-baris digabung dengan newline', () {
      final events = SseParser().add('data: a\ndata: b\n\n');
      expect(events.single.data, 'a\nb');
      expect(events.single.event, 'message');
    });
  });

  group('Session', () {
    test('fromLogin → encode → decode', () {
      final now = DateTime(2026, 12, 10, 10);
      final s = Session.fromLogin({
        'token': 'abc',
        'expiresIn': 604800,
        'user': {'id': 'u1', 'name': 'Mama Ria', 'email': 'mama.ria@ikatera.test', 'isDemo': true},
      }, now: now);
      expect(s.expiresAt, now.add(const Duration(days: 7)));
      expect(s.user.initials, 'MR');
      final back = Session.decode(s.encode())!;
      expect(back.token, 'abc');
      expect(back.user.isDemo, isTrue);
      expect(back.isExpired(now), isFalse);
      expect(back.isExpired(now.add(const Duration(days: 7))), isTrue);
      expect(Session.decode('rusak'), isNull);
    });
  });

  group('authRedirect', () {
    test('memuat → splash; belum masuk → Masuk; sudah masuk → chat', () {
      expect(authRedirect(loading: true, loggedIn: false, location: AppRoutes.chat), AppRoutes.splash);
      expect(authRedirect(loading: false, loggedIn: false, location: AppRoutes.chat), AppRoutes.login);
      expect(authRedirect(loading: false, loggedIn: false, location: AppRoutes.login), isNull);
      expect(authRedirect(loading: false, loggedIn: true, location: AppRoutes.login), AppRoutes.chat);
      expect(authRedirect(loading: false, loggedIn: true, location: AppRoutes.approvals), isNull);
    });
  });

  group('ApprovalDecider', () {
    test('coba lagi setelah koneksi putus memakai kunci idempotensi yang SAMA', () async {
      final fakes = Fakes();
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      fakes.approvals.approveErrors.add(const ApiException(code: 'NETWORK_ERROR', message: 'Tidak ada koneksi.'));
      final card = mapCard('approval', approvalPayload()) as ApprovalCardData;
      final decider = container.read(approvalDeciderProvider);

      await expectLater(decider.approve(card), throwsA(isA<ApiException>()));
      await decider.approve(card);

      final keys = fakes.approvals.approveCalls.map((c) => c.key).toSet();
      expect(fakes.approvals.approveCalls, hasLength(2));
      expect(keys, hasLength(1));
    });

    test('kunci idempotensi acak 32 heksadesimal', () {
      expect(newIdempotencyKey(), matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(newIdempotencyKey(), isNot(newIdempotencyKey()));
    });
  });
}
