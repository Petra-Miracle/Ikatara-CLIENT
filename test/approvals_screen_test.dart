import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/widgets/approval_card.dart';
import 'package:ikatara/core/widgets/state_views.dart';
import 'package:ikatara/features/approvals/presentation/approvals_screen.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/chat/data/card_mapper.dart';
import 'package:ikatara/features/chat/data/chat_models.dart';

import 'fakes.dart';

/// Layar 360dp (lebar HP kecil) supaya luapan teks ikut tertangkap.
Future<void> pumpApprovals(WidgetTester tester, Fakes fakes, {bool dark = false}) async {
  tester.view.physicalSize = const Size(360 * 3, 1700 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: fakes.overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      builder: ikateraAppBuilder,
      theme: dark ? AppTheme.dark() : AppTheme.light(),
      home: const ApprovalsScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('antrean berisi: kepala menampilkan jumlah usulan (${dark ? 'gelap' : 'terang'})', (tester) async {
      final fakes = Fakes();
      fakes.approvals.pendingValue = [
        mapCard('approval', approvalPayload()) as ApprovalCardData,
        mapCard('approval', approvalPayload(riskLevel: 'HIGH', toolName: 'reject_or_cancel_order')) as ApprovalCardData,
      ];
      await pumpApprovals(tester, fakes, dark: dark);

      expect(find.text('2'), findsOneWidget);
      expect(find.text('usulan menunggu keputusanmu'), findsOneWidget);
      expect(find.bySemanticsLabel('2 usulan menunggu keputusanmu'), findsOneWidget);
      expect(find.byType(ApprovalCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('antrean kosong: tanpa kepala, tampil EmptyState', (tester) async {
    await pumpApprovals(tester, Fakes());

    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Tidak ada yang menunggu'), findsOneWidget);
    expect(find.text('usulan menunggu keputusanmu'), findsNothing);
  });
}
