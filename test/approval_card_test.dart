import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:ikatara/core/marketplace.dart';
import 'package:ikatara/core/risk_level.dart';
import 'package:ikatara/core/widgets/approval_card.dart';
import 'package:ikatara/core/widgets/ik_ui.dart';

import 'helpers.dart';

void main() {
  Widget card(
    RiskLevel level, {
    required VoidCallback onApprove,
    VoidCallback? onReject,
    VoidCallback? onEdit,
    bool busy = false,
  }) =>
      wrap(
        ApprovalCard(
          riskLevel: level,
          title: 'Terima pesanan & samakan stok',
          impact: 'Stok Selendang Tenun Sumba 3 → 1 di semua toko.',
          steps: const ['Terima pesanan di Shopee', 'Samakan stok di Tokopedia dan TikTok Shop'],
          affectedMarketplaces: Marketplace.values,
          timeLabel: '10 menit lalu',
          expiryLabel: 'Berlaku 23 jam lagi',
          onApprove: onApprove,
          onReject: onReject ?? () {},
          onEdit: onEdit ?? () {},
          busy: busy,
        ),
      );

  testWidgets('menampilkan badge, judul, langkah, dampak, toko terdampak', (tester) async {
    await tester.pumpWidget(card(RiskLevel.medium, onApprove: () {}));
    expect(find.text('Perlu persetujuan'), findsOneWidget);
    expect(find.text('Terima pesanan & samakan stok'), findsOneWidget);
    expect(find.text('Terima pesanan di Shopee'), findsOneWidget);
    expect(find.text('Stok Selendang Tenun Sumba 3 → 1 di semua toko.'), findsOneWidget);
    for (final m in Marketplace.values) {
      expect(find.text(m.label), findsOneWidget);
    }
    expect(find.text('Berlaku 23 jam lagi'), findsOneWidget);
  });

  testWidgets('MEDIUM: Setujui langsung memanggil onApprove', (tester) async {
    var approved = 0;
    await tester.pumpWidget(card(RiskLevel.medium, onApprove: () => approved++));
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(approved, 1);
    expect(find.byType(FDialog), findsNothing);
  });

  testWidgets('HIGH: wajib dialog konfirmasi kedua berisi dampak; Batal tidak menyetujui', (tester) async {
    var approved = 0;
    await tester.pumpWidget(card(RiskLevel.high, onApprove: () => approved++));
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(find.byType(FDialog), findsOneWidget);
    expect(
      find.descendant(of: find.byType(FDialog), matching: find.text('Stok Selendang Tenun Sumba 3 → 1 di semua toko.')),
      findsOneWidget,
    );
    expect(approved, 0);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(approved, 0);
  });

  testWidgets('HIGH: "Ya, lanjutkan" baru memanggil onApprove', (tester) async {
    var approved = 0;
    await tester.pumpWidget(card(RiskLevel.high, onApprove: () => approved++));
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, lanjutkan'));
    await tester.pumpAndSettle();
    expect(approved, 1);
  });

  testWidgets('Ubah memanggil onEdit tanpa menyetujui', (tester) async {
    var edited = 0;
    var approved = 0;
    await tester.pumpWidget(card(RiskLevel.high, onApprove: () => approved++, onEdit: () => edited++));
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(edited, 1);
    expect(approved, 0);
    expect(find.byType(FDialog), findsNothing);
  });

  testWidgets('Tolak memanggil onReject', (tester) async {
    var rejected = 0;
    await tester.pumpWidget(card(RiskLevel.medium, onApprove: () {}, onReject: () => rejected++));
    await tester.tap(find.text('Tolak'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(rejected, 1);
  });

  testWidgets('busy menonaktifkan semua tombol (cegah klik ganda)', (tester) async {
    var approved = 0;
    var edited = 0;
    await tester.pumpWidget(card(RiskLevel.medium, onApprove: () => approved++, onEdit: () => edited++, busy: true));
    await tester.tap(find.text('Setujui'));
    await tester.tap(find.text('Ubah'));
    // Bukan pumpAndSettle: tombol menampilkan indikator putar selama diproses.
    await tester.pump(const Duration(milliseconds: 300));
    expect(approved, 0);
    expect(edited, 0);
  });

  testWidgets('tombol memenuhi target sentuh 48dp', (tester) async {
    await tester.pumpWidget(card(RiskLevel.medium, onApprove: () {}));
    for (final label in ['Setujui', 'Ubah', 'Tolak']) {
      final size = tester.getSize(find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is IkButton)).first);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
  });

  testWidgets('sudah diputuskan: tombol diganti status', (tester) async {
    await tester.pumpWidget(wrap(ApprovalCard(
      riskLevel: RiskLevel.medium,
      title: 'X',
      impact: 'Y',
      onApprove: () {},
      onReject: () {},
      decision: const ApprovalDecisionView.approved(),
    )));
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Setujui'), findsNothing);
  });
}
