import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/theme_mode.dart';
import 'package:ikatara/core/network/health.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/settings/presentation/settings_screen.dart';

import 'fakes.dart';

/// Layar Pengaturan di 360dp. Pemeriksaan `/health` diganti nilai tetap
/// supaya tes tidak bergantung pada jaringan.
Future<ProviderContainer> pumpSettings(WidgetTester tester, {bool dark = false, bool healthy = true}) async {
  tester.view.physicalSize = const Size(360 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final fakes = Fakes();
  final container = ProviderContainer(
    overrides: [...fakes.overrides, serverHealthProvider.overrideWith((ref) async => healthy)],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(builder: ikateraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const SettingsScreen()),
  ));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  for (final dark in [false, true]) {
    testWidgets('akun, tampilan, koneksi tampil tanpa error (360dp ${dark ? 'gelap' : 'terang'})', (tester) async {
      await pumpSettings(tester, dark: dark);
      expect(find.text('Mama Ria'), findsOneWidget);
      expect(find.text('mama.ria@ikatera.test'), findsOneWidget);
      expect(find.text('Akun demo'), findsOneWidget);
      for (final label in ['Ikuti HP', 'Terang', 'Gelap']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Koneksi'), findsOneWidget);
      expect(find.text('Server'), findsNothing);
      expect(find.text('Tersambung'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('server tidak menjawab → "Tidak tersambung"', (tester) async {
    await pumpSettings(tester, healthy: false);
    expect(find.text('Tidak tersambung'), findsOneWidget);
  });

  testWidgets('pilih Gelap → tema berubah', (tester) async {
    final container = await pumpSettings(tester);
    expect(container.read(themeModeProvider), ThemeMode.system);
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('Keluar → sesi dihapus', (tester) async {
    final container = await pumpSettings(tester);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(container.read(sessionProvider).value, isNull);
  });
}
