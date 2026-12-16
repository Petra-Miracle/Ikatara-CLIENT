import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';

import 'fakes.dart';

/// Semua layar utama harus tetap terbaca & tidak meluap (RenderFlex
/// overflow) saat pengguna memperbesar teks sistem sampai 200%.
/// AGENTS.md §11.1 butir 12: aksesibilitas, target sentuh & teks >= 14sp.
Future<ProviderContainer> pumpRoutedAt(WidgetTester tester, Fakes fakes, {String? at, double scale = 2.0}) async {
  tester.view.physicalSize = const Size(390 * 3, 1500 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(overrides: fakes.overrides);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  final router = container.read(routerProvider);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(builder: ikateraAppBuilder, theme: AppTheme.light(), routerConfig: router),
  ));
  await tester.pumpAndSettle();
  if (at != null) {
    router.push(at);
    await tester.pumpAndSettle();
  }
  return container;
}

void main() {
  const routes = <(String, String)>[
    ('room chat', AppRoutes.chat),
    ('ringkasan', AppRoutes.dashboard),
    ('persetujuan', AppRoutes.approvals),
    ('rencana produksi', AppRoutes.production),
    ('aturan toko', AppRoutes.storeRules),
    ('riwayat aktivitas', AppRoutes.activityLog),
    ('toko terhubung', AppRoutes.stores),
    ('draf produk', AppRoutes.listingDrafts),
    ('impor laporan', AppRoutes.imports),
    ('pengaturan', AppRoutes.settings),
    ('bantuan', AppRoutes.help),
  ];

  for (final (name, route) in routes) {
    testWidgets('teks 200%: $name tidak meluap', (tester) async {
      await pumpRoutedAt(tester, Fakes(), at: route == AppRoutes.chat ? null : route);
      expect(tester.takeException(), isNull, reason: 'Layar "$name" meluap pada skala teks 200%.');
    });
  }
}
