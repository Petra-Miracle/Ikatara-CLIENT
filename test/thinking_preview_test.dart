import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/features/chat/application/thinking_preview.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

void main() {
  group('thinkingPreviewFor', () {
    test('sapaan & obrolan singkat → tanpa kerangka', () {
      for (final p in ['hai', 'Hi!', 'halo ikatara', 'Selamat pagi', 'terima kasih', 'oke', 'apa kabar?', 'hai, apa kabar?']) {
        expect(thinkingPreviewFor(p), ThinkingPreview.none, reason: p);
      }
    });

    test('omzet, laporan, prediksi, /ikatara → kerangka grafik', () {
      for (final p in [
        'Berapa omzet bulan ini?',
        'bandingkan penjualan shopee dan tokopedia',
        'Kapan Selendang Sumba habis? prediksi dong',
        '/ikatara@shopee/TenunMamaRia',
        '/ikatara',
      ]) {
        expect(thinkingPreviewFor(p), ThinkingPreview.chart, reason: p);
      }
    });

    test('pesanan, stok, terlaris, tren, jawaban stok → kerangka daftar', () {
      for (final p in ['Ada pesanan baru?', 'Produk apa yang stoknya menipis?', 'Produk terlaris apa?', 'Lagi tren apa?', 'Ada', 'Ada 2', 'Habis']) {
        expect(thinkingPreviewFor(p), ThinkingPreview.list, reason: p);
      }
    });

    test('pertanyaan lain → baris teks', () {
      for (final p in ['Bagaimana cara menulis deskripsi yang menarik untuk pembeli?', 'jelaskan cara kerja aplikasi ini', null, '']) {
        expect(thinkingPreviewFor(p), ThinkingPreview.text, reason: '$p');
      }
    });
  });

  group('WorkingStatus mengikuti kalimat penjual', () {
    Future<void> pumpStatus(WidgetTester tester, String prompt) async {
      await tester.pumpWidget(ProviderScope(child: MaterialApp(theme: AppTheme.light(), home: Scaffold(body: WorkingStatus(prompt: prompt)))));
      await tester.pump(WorkingStatus.skeletonAfter + const Duration(milliseconds: 300));
    }

    Future<void> dispose(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
    }

    testWidgets('"hai" → hanya status berpikir, tanpa kerangka', (tester) async {
      await pumpStatus(tester, 'hai');
      expect(find.text(WorkingStatus.workingText), findsOneWidget);
      expect(find.byKey(const ValueKey('skeleton-chart')), findsNothing);
      expect(find.byKey(const ValueKey('skeleton-text')), findsNothing);
      expect(find.byKey(const ValueKey('skeleton-list')), findsNothing);
      await dispose(tester);
    });

    testWidgets('omzet → kerangka grafik', (tester) async {
      await pumpStatus(tester, 'Berapa omzet bulan ini?');
      expect(find.byKey(const ValueKey('skeleton-chart')), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('pesanan → kerangka daftar', (tester) async {
      await pumpStatus(tester, 'Ada pesanan baru?');
      expect(find.byKey(const ValueKey('skeleton-list')), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('pertanyaan biasa → baris teks (seperti mengetik)', (tester) async {
      await pumpStatus(tester, 'Bagaimana cara menulis deskripsi yang menarik?');
      expect(find.byKey(const ValueKey('skeleton-text')), findsOneWidget);
      expect(find.byKey(const ValueKey('skeleton-chart')), findsNothing);
      await dispose(tester);
    });
  });
}
