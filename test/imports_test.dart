import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/imports/application/imports_controller.dart';
import 'package:ikatara/features/imports/data/imports_repository.dart';
import 'package:ikatara/features/imports/presentation/imports_screen.dart';

import 'fakes.dart';

final csvFile = ReportFile(name: 'laporan.csv', bytes: Uint8List.fromList(utf8.encode('a,b\n1,2')));

const fields = [
  {'key': 'orderDate', 'label': 'Tanggal pesanan', 'required': true},
  {'key': 'orderNumber', 'label': 'Nomor pesanan', 'required': true},
  {'key': 'productName', 'label': 'Nama produk', 'required': true},
  {'key': 'quantity', 'label': 'Jumlah', 'required': true},
  {'key': 'unitPrice', 'label': 'Harga satuan', 'required': false},
  {'key': 'total', 'label': 'Total harga produk', 'required': false},
  {'key': 'status', 'label': 'Status pesanan', 'required': false},
];

/// Pratinjau seperti backend: kolom "Waktu" tidak dikenali, "Nama Pembeli" disamarkan.
ImportPreview previewWithMissingDate() => ImportPreview.fromJson({
      'fileName': 'laporan.csv',
      'rowCount': 4,
      'headers': ['Waktu', 'No Pesanan', 'Produk', 'Jumlah', 'Harga', 'Nama Pembeli'],
      'mapping': {'orderNumber': 'No Pesanan', 'productName': 'Produk', 'quantity': 'Jumlah', 'unitPrice': 'Harga'},
      'missing': ['orderDate'],
      'personalColumns': ['Nama Pembeli'],
      'unusedColumns': ['Waktu'],
      'preview': [
        ['01/12/2026', 'INV-1', 'Selendang Tenun Sumba', '1', '210.000', '•••'],
      ],
      'fields': fields,
    });

void main() {
  group('validasi lokal', () {
    test('ekstensi, ukuran, .xls lama', () {
      expect(checkReportFile(csvFile), isNull);
      expect(checkReportFile(ReportFile(name: 'a.XLSX', bytes: Uint8List(10))), isNull);
      expect(checkReportFile(ReportFile(name: 'a.xls', bytes: Uint8List(10))), contains('.xls lama'));
      expect(checkReportFile(ReportFile(name: 'a.pdf', bytes: Uint8List(10))), contains('.csv atau .xlsx'));
      expect(checkReportFile(ReportFile(name: 'a.csv', bytes: Uint8List(maxReportBytes + 1))), contains('terlalu besar'));
    });

    test('field wajib + harga salah satu', () {
      final info = [for (final f in fields) ImportFieldInfo(key: f['key']! as String, label: f['label']! as String, required: f['required']! as bool)];
      expect(missingImportFields({'orderDate': 'a', 'orderNumber': 'b', 'productName': 'c', 'quantity': 'd', 'total': 'e'}, info), isEmpty);
      expect(missingImportFields({'orderNumber': 'b', 'productName': 'c', 'quantity': 'd'}, info),
          ['Tanggal pesanan', 'Harga satuan atau Total harga produk']);
    });

    test('pratinjau: kolom pribadi tidak bisa dipilih; contoh dari baris pertama', () {
      final p = previewWithMissingDate();
      expect(p.selectableHeaders, isNot(contains('Nama Pembeli')));
      expect(p.sampleOf('Produk'), 'Selendang Tenun Sumba');
    });
  });

  group('layar', () {
    Future<Fakes> pump(WidgetTester tester, {bool dark = false}) async {
      tester.view.physicalSize = const Size(390 * 3, 1700 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(builder: ikateraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const ImportsScreen()),
      ));
      await tester.pumpAndSettle();
      return fakes;
    }

    for (final dark in [false, true]) {
      testWidgets('riwayat impor: kartu file, toko, jumlah baris, badge data impor (360dp ${dark ? 'gelap' : 'terang'})', (tester) async {
        tester.view.physicalSize = const Size(360 * 3, 1700 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final fakes = Fakes();
        fakes.imports.listValue = [
          ImportJob.fromJson({
            'id': 'j1',
            'fileName': 'Laporan_Pesanan_Shopee_Desember_2026_TenunMamaRia.xlsx',
            'storeName': 'Tenun Mama Ria',
            'marketplace': 'SHOPEE',
            'rowsImported': 120,
            'rowsSkipped': 3,
            'createdAt': '2026-12-10T02:00:00.000Z',
            'periodStart': '2026-11-01T00:00:00.000Z',
            'periodEnd': '2026-11-30T00:00:00.000Z',
          })!,
        ];
        final container = ProviderContainer(overrides: fakes.overrides);
        addTearDown(container.dispose);
        await container.read(sessionProvider.future);
        await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(builder: ikateraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const ImportsScreen()),
        ));
        await tester.pumpAndSettle();

        expect(find.text('Laporan_Pesanan_Shopee_Desember_2026_TenunMamaRia.xlsx'), findsOneWidget);
        expect(find.text('Tenun Mama Ria'), findsOneWidget);
        expect(find.text('Shopee'), findsOneWidget);
        expect(find.textContaining('120 baris masuk, 3 dilewati'), findsOneWidget);
        expect(find.textContaining('Data impor'), findsOneWidget);
        expect(find.text('Belum ada laporan'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('awal: penjelasan privasi + riwayat kosong; mode gelap aman', (tester) async {
      await pump(tester, dark: true);
      expect(find.text('Nama, alamat, dan nomor HP pembeli tidak disimpan.'), findsOneWidget);
      expect(find.text('Belum ada laporan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('file salah ditolak sebelum dikirim', (tester) async {
      final fakes = await pump(tester);
      fakes.pickedFile = ReportFile(name: 'laporan.xls', bytes: Uint8List(10));
      await tester.tap(find.text('Pilih file laporan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('.xls lama'), findsOneWidget);
      expect(fakes.imports.calls, isEmpty);
    });

    testWidgets('pilih file → kolom tanggal belum dikenali → pilih kolom & toko → impor → ringkasan', (tester) async {
      final fakes = await pump(tester);
      fakes.pickedFile = csvFile;
      fakes.imports.nextPreview = previewWithMissingDate();
      await tester.tap(find.text('Pilih file laporan'));
      await tester.pumpAndSettle();

      expect(find.text('Periksa laporan'), findsOneWidget);
      expect(find.text('Belum dipilih: Tanggal pesanan.'), findsOneWidget);
      expect(find.textContaining('tidak dibaca dan tidak disimpan: Nama Pembeli'), findsOneWidget);
      expect(find.text('Contoh: Selendang Tenun Sumba'), findsOneWidget);
      final importButton = find.widgetWithText(IkButton, 'Impor 4 baris');
      expect(tester.widget<IkButton>(importButton).onPressed, isNull);

      // Petakan tanggal ke kolom "Waktu".
      await tester.tap(find.byKey(const ValueKey('field-orderDate-null')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Waktu').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Belum dipilih'), findsNothing);
      expect(find.text('Contoh: 01/12/2026'), findsOneWidget);

      // Toko tujuan.
      await tester.tap(find.text('Shopee'));
      await tester.enterText(find.byType(TextField), 'Tenun Mama Ria');
      await tester.pumpAndSettle();
      expect(tester.widget<IkButton>(importButton).onPressed, isNotNull);

      await tester.tap(importButton);
      await tester.pumpAndSettle();
      expect(fakes.imports.calls, ['preview:laporan.csv', 'import:laporan.csv:SHOPEE:Tenun Mama Ria']);
      expect(fakes.imports.lastMapping, {
        'orderNumber': 'No Pesanan',
        'productName': 'Produk',
        'quantity': 'Jumlah',
        'unitPrice': 'Harga',
        'orderDate': 'Waktu',
      });
      expect(find.text('Laporan masuk'), findsOneWidget);
      expect(find.textContaining('Baris 5'), findsOneWidget);
      expect(find.textContaining('Tas Anyaman Misterius'), findsOneWidget);

      await tester.tap(find.text('Oke'));
      await tester.pumpAndSettle();
      expect(find.text('Unggah laporan'), findsOneWidget); // kembali ke layar awal
    });

    testWidgets('satu kolom hanya untuk satu data', (tester) async {
      final fakes = await pump(tester);
      fakes.pickedFile = csvFile;
      fakes.imports.nextPreview = previewWithMissingDate();
      await tester.tap(find.text('Pilih file laporan'));
      await tester.pumpAndSettle();
      // "Harga" dipindah ke Total → Harga satuan jadi kosong.
      await tester.tap(find.byKey(const ValueKey('field-total-null')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harga').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('field-unitPrice-null')), findsOneWidget);
      expect(find.byKey(const ValueKey('field-total-Harga')), findsOneWidget);
    });

    testWidgets('server menolak → pesan tampil, tetap di layar periksa', (tester) async {
      final fakes = await pump(tester);
      fakes.pickedFile = csvFile;
      fakes.imports.nextPreview = ImportPreview.fromJson({
        ...{
          'fileName': 'laporan.csv',
          'rowCount': 1,
          'headers': ['tanggal_pesanan', 'nomor_pesanan', 'nama_produk', 'jumlah', 'total'],
          'mapping': {'orderDate': 'tanggal_pesanan', 'orderNumber': 'nomor_pesanan', 'productName': 'nama_produk', 'quantity': 'jumlah', 'total': 'total'},
          'missing': <String>[],
          'personalColumns': <String>[],
          'unusedColumns': <String>[],
          'preview': <List<String>>[],
          'fields': fields,
        },
      });
      await tester.tap(find.text('Pilih file laporan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shopee'));
      await tester.enterText(find.byType(TextField), 'TenunMamaRia');
      await tester.pumpAndSettle();
      fakes.imports.failNext = const ApiException(code: 'CONFLICT', message: 'Toko "TenunMamaRia" di Shopee sudah terhubung.');
      await tester.tap(find.text('Impor 1 baris'));
      await tester.pumpAndSettle();
      expect(find.text('Toko "TenunMamaRia" di Shopee sudah terhubung.'), findsOneWidget);
      expect(find.text('Periksa laporan'), findsOneWidget);
    });

    testWidgets('lihat template + salin', (tester) async {
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pump(tester);
      await tester.tap(find.text('Lihat format template'));
      await tester.pumpAndSettle();
      expect(find.textContaining('tanggal_pesanan,nomor_pesanan'), findsOneWidget);
      await tester.tap(find.text('Salin'));
      await tester.pumpAndSettle();
      expect(find.text('Template disalin.'), findsOneWidget);
      expect(copied, hasLength(1));
    });
  });
}
