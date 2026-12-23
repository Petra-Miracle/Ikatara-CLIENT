import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme/forui_theme.dart';
import 'package:ikatara/core/risk_level.dart';
import 'package:ikatara/core/widgets/approval_card.dart';
import 'package:ikatara/core/widgets/ik_layout.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';

import 'fakes.dart';

void _screen(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _pumpWidget(WidgetTester tester, Widget child, {bool reduceMotion = false}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    builder: ikataraAppBuilder,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(body: child),
      ),
    ),
  ),
);

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  test('sakelar mati terlihat di kartu (≥3:1), terang & gelap', () {
    expect(_contrast(switchOffColor(lightColors), IkataraColors.light.surface), greaterThanOrEqualTo(3));
    expect(_contrast(switchOffColor(darkColors), IkataraColors.dark.surface), greaterThanOrEqualTo(3));
  });

  testWidgets('baris: nilai kanan menempel ke tepi, judul dapat sisa lebarnya', (tester) async {
    _screen(tester, const Size(360, 800));
    await _pumpWidget(
      tester,
      const IkRow(title: 'Selendang Tenun Sumba motif kuda', trailing: Icon(Icons.circle, size: 20, key: Key('nilai'))),
    );
    expect(tester.getTopRight(find.byKey(const Key('nilai'))).dx, 360 - 16);
    expect(tester.getSize(find.byType(Column).first).width, greaterThan(250));
  });

  testWidgets('kartu persetujuan: Setujui selebar kartu, Ubah & Tolak di bawahnya', (tester) async {
    _screen(tester, const Size(320, 800), textScale: 1.3);
    var approved = 0;
    await _pumpWidget(
      tester,
      SingleChildScrollView(
        child: ApprovalCard(
          riskLevel: RiskLevel.medium,
          title: 'Ubah stok',
          impact: '3 ke 1',
          onApprove: () => approved++,
          onReject: () {},
          onEdit: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('Tolak')).dy, greaterThan(tester.getBottomLeft(find.text('Setujui')).dy));
    expect(tester.getCenter(find.text('Ubah')).dy, tester.getCenter(find.text('Tolak')).dy);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(approved, 1);
  });

  testWidgets('kerangka memuat diam bila animasi dikurangi', (tester) async {
    await _pumpWidget(tester, const IkListSkeleton(), reduceMotion: true);
    await tester.pumpAndSettle(); // akan habis waktu bila masih berdenyut
    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
  });

  for (final (name, size, scale) in const [
    ('HP mendatar', Size(800, 360), 1.0),
    ('HP kecil', Size(320, 568), 1.3),
    ('tablet', Size(1024, 1366), 1.0),
  ]) {
    testWidgets('$name: semua layar & menu samping tidak meluap', (tester) async {
      _screen(tester, size, textScale: scale);
      final container = ProviderContainer(overrides: Fakes().overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(builder: ikataraAppBuilder, theme: AppTheme.light(), routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'chat');

      await tester.tap(find.byTooltip('Buka menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'menu samping');
      await tester.tapAt(Offset(size.width - 4, size.height / 2));
      await tester.pumpAndSettle();

      for (final route in [
        AppRoutes.dashboard, AppRoutes.approvals, AppRoutes.production, AppRoutes.storeRules, AppRoutes.activityLog,
        AppRoutes.stores, AppRoutes.listingDrafts, AppRoutes.imports, AppRoutes.settings, AppRoutes.help,
      ]) {
        router.push(route);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
        router.pop();
        await tester.pumpAndSettle();
      }
    });
  }
}
