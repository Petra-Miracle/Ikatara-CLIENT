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
Future<ProviderContainer> pumpSettings(WidgetTester tester, {bool dark = false, bool healthy = true, Fakes? fakes}) async {
  tester.view.physicalSize = const Size(360 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [...(fakes ?? Fakes()).overrides, serverHealthProvider.overrideWith((ref) async => healthy)],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(builder: ikataraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: const SettingsScreen()),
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

  testWidgets('akun demo: Kembalikan data demo → konfirmasi → reset dipanggil', (tester) async {
    final fakes = Fakes();
    await pumpSettings(tester, fakes: fakes);
    await tester.scrollUntilVisible(find.text('Kembalikan data demo'), 200);
    await tester.tap(find.text('Kembalikan data demo'));
    await tester.pumpAndSettle();
    expect(find.text('Kembalikan data demo?'), findsOneWidget);

    // Batal → tidak ada yang direset.
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(fakes.demo.resetCalls, 0);

    await tester.tap(find.text('Kembalikan data demo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, kembalikan'));
    await tester.pumpAndSettle();
    expect(fakes.demo.resetCalls, 1);
    expect(find.text('Data demo sudah kembali seperti semula'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
