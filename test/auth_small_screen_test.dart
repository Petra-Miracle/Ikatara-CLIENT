import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/auth/data/auth_repository.dart';
import 'package:ikatara/features/auth/presentation/auth_screen.dart';
import 'package:ikatara/features/auth/presentation/forgot_password_screen.dart';

import 'auth_test.dart' show FakeAuthRepository;
import 'fakes.dart';

/// QA Fase 4: layar Masuk/Daftar/Lupa sandi di HP kecil (360×640 dp),
/// teks diperbesar, keyboard terbuka, terang & gelap. Tidak boleh ada luapan.
Future<void> pumpSmall(
  WidgetTester tester,
  Widget home, {
  required double textScale,
  required bool keyboard,
  required bool dark,
}) async {
  tester.view.physicalSize = const Size(360 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  // Keyboard ±300 dp.
  if (keyboard) tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final fakes = Fakes();
  fakes.storage.session = null;
  final container = ProviderContainer(
    overrides: [...fakes.overrides, authRepositoryProvider.overrideWithValue(FakeAuthRepository())],
  );
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(builder: ikataraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: home),
  ));
  await tester.pumpAndSettle();
}

void main() {
  final screens = <String, Widget>{
    'Masuk': const AuthScreen(),
    'Daftar': const AuthScreen(initialTab: 1),
    'Lupa sandi': const ForgotPasswordScreen(),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final scale in [1.0, 1.3, 1.5]) {
      for (final keyboard in [false, true]) {
        for (final dark in [false, true]) {
          final desc = '$name · 360×640 · teks ${scale}x · ${keyboard ? 'keyboard' : 'tanpa keyboard'} · ${dark ? 'gelap' : 'terang'}';
          testWidgets(desc, (tester) async {
            await pumpSmall(tester, screen, textScale: scale, keyboard: keyboard, dark: dark);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
}
