import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/auth/data/auth_repository.dart';
import 'package:ikatara/features/auth/data/session.dart';
import 'package:ikatara/features/auth/presentation/auth_screen.dart';
import 'package:ikatara/features/auth/presentation/forgot_password_screen.dart';

import 'fakes.dart';

class FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  Object? failWith;
  var isNewUser = false;

  Session _session({bool demo = false}) => Session(
        token: 'tok',
        expiresAt: DateTime.now().add(const Duration(days: 7)),
        user: SessionUser(id: 'u9', name: 'Ina Lewa', email: 'ina@contoh.test', isDemo: demo),
        isNewUser: isNewUser,
      );

  Future<Session> _answer(String call, {bool demo = false}) async {
    calls.add(call);
    if (failWith != null) throw failWith!;
    return _session(demo: demo);
  }

  @override
  Future<Session> login(String email, String password) => _answer('login:$email');

  @override
  Future<Session> register({required String name, required String storeName, required String email, required String password}) =>
      _answer('register:$name|$storeName|$email');

  @override
  Future<Session> googleLogin(String idToken) => _answer('google:$idToken');

  @override
  Future<Session> demoLogin() => _answer('demo', demo: true);

  @override
  Future<String> requestPasswordReset(String email) async {
    calls.add('forgot:$email');
    if (failWith != null) throw failWith!;
    return 'Kalau email itu terdaftar, kode 6 angka sudah kami kirim.';
  }

  @override
  Future<Session> resetPassword({required String email, required String code, required String password}) =>
      _answer('reset:$email|$code');
}

/// Belum masuk: penyimpanan sesi kosong.
Future<(ProviderContainer, FakeAuthRepository, MemorySessionStorage)> pumpAuth(WidgetTester tester, Widget home, {bool dark = false, FakeGoogleAuth? google}) async {
  tester.view.physicalSize = const Size(390 * 3, 1100 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // "Kurangi gerakan": garis tenun berhenti berdenyut (dan pumpAndSettle bisa selesai).
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final fakes = Fakes();
  if (google != null) fakes.google = google;
  final storage = fakes.storage..session = null;
  final auth = FakeAuthRepository();
  final container = ProviderContainer(overrides: [...fakes.overrides, authRepositoryProvider.overrideWithValue(auth)]);
  addTearDown(container.dispose);
  await container.read(sessionProvider.future);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(builder: ikataraAppBuilder, theme: dark ? AppTheme.dark() : AppTheme.light(), home: home),
  ));
  await tester.pumpAndSettle();
  return (container, auth, storage);
}

Finder field(String label) => find.widgetWithText(FTextFormField, label);

void main() {
  group('layar Masuk/Daftar', () {
    testWidgets('toggle pindah tab: judul hero & form berganti', (tester) async {
      await pumpAuth(tester, const AuthScreen());
      expect(find.text('Selamat datang kembali.'), findsOneWidget);
      expect(find.widgetWithText(FButton, 'Masuk'), findsOneWidget);

      await tester.tap(find.text('Daftar').first);
      await tester.pumpAndSettle();
      expect(find.text('Mulai jualan lebih ringan.'), findsOneWidget);
      expect(find.text('Selamat datang kembali.'), findsNothing);
      expect(field('Nama toko'), findsOneWidget);

      await tester.ensureVisible(find.text('Masuk', skipOffstage: false).last);
      await tester.tap(find.textContaining('Sudah punya akun?'));
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang kembali.'), findsOneWidget);
    });

    testWidgets('validasi: field kosong → pesan error, hilang setelah diisi benar', (tester) async {
      final (_, auth, _) = await pumpAuth(tester, const AuthScreen());
      await tester.tap(find.widgetWithText(FButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(field('Email'), 'bukan-email');
      await tester.tap(find.widgetWithText(FButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Format email belum benar'), findsOneWidget);

      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'rahasia-123');
      await tester.tap(find.widgetWithText(FButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('wajib diisi'), findsNothing);
      expect(auth.calls, ['login:ina@contoh.test']);
    });

    testWidgets('tombol mata menampilkan/menyembunyikan kata sandi', (tester) async {
      await pumpAuth(tester, const AuthScreen());
      bool obscured() => tester.widget<EditableText>(find.descendant(of: field('Kata sandi'), matching: find.byType(EditableText))).obscureText;
      expect(obscured(), isTrue);
      await tester.tap(find.byTooltip('Tampilkan kata sandi'));
      await tester.pump();
      expect(obscured(), isFalse);
      await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
      await tester.pump();
      expect(obscured(), isTrue);
    });

    testWidgets('error server tampil sebagai banner, bukan dialog', (tester) async {
      final (_, auth, _) = await pumpAuth(tester, const AuthScreen());
      auth.failWith = const ApiException(code: 'UNAUTHORIZED', message: 'Email atau kata sandi salah.', statusCode: 401);
      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'salah-123');
      await tester.tap(find.widgetWithText(FButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('"Ingat saya" dimatikan → sesi tidak disimpan di perangkat', (tester) async {
      final (container, _, storage) = await pumpAuth(tester, const AuthScreen());
      await tester.tap(find.text('Ingat saya'));
      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'rahasia-123');
      await tester.tap(find.widgetWithText(FButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(container.read(sessionProvider).value?.user.name, 'Ina Lewa');
      expect(storage.session, isNull);
    });

    testWidgets('Google: pemilih akun ditutup → tetap di layar; dipilih → masuk', (tester) async {
      final google = FakeGoogleAuth(available: true)..token = null;
      final (container, auth, _) = await pumpAuth(tester, const AuthScreen(), google: google);
      await tester.ensureVisible(find.text('Google'));
      await tester.tap(find.text('Google'));
      await tester.pumpAndSettle();
      expect(auth.calls, isEmpty);
      expect(container.read(sessionProvider).value, isNull);

      google.token = 'tok-g';
      await tester.tap(find.text('Google'));
      await tester.pumpAndSettle();
      expect(auth.calls, ['google:tok-g']);
      expect(container.read(sessionProvider).value?.user.name, 'Ina Lewa');
    });

    testWidgets('Akun Demo masuk tanpa mengetik; Google disembunyikan bila belum dikonfigurasi', (tester) async {
      final (container, auth, storage) = await pumpAuth(tester, const AuthScreen());
      expect(find.text('Google'), findsNothing);
      await tester.ensureVisible(find.text('Akun Demo'));

      await tester.tap(find.text('Akun Demo'));
      await tester.pumpAndSettle();
      expect(auth.calls, ['demo']);
      expect(container.read(sessionProvider).value?.user.isDemo, isTrue);
      expect(storage.session, isNotNull);
    });

    testWidgets('daftar: sandi tidak sama & persetujuan wajib; sukses → pengguna baru', (tester) async {
      final (container, auth, _) = await pumpAuth(tester, const AuthScreen(initialTab: 1));
      auth.isNewUser = true;
      await tester.enterText(field('Nama lengkap'), 'Ina Lewa');
      await tester.enterText(field('Nama toko'), 'Tenun Ina');
      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'rahasia-123');
      await tester.enterText(field('Ulangi kata sandi'), 'rahasia-124');
      await tester.ensureVisible(find.widgetWithText(FButton, 'Buat akun'));
      await tester.tap(find.widgetWithText(FButton, 'Buat akun'));
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi tidak sama.'), findsOneWidget);
      expect(find.text('Centang persetujuan dulu.'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(field('Ulangi kata sandi'), 'rahasia-123');
      await tester.tap(find.byType(FCheckbox));
      await tester.ensureVisible(find.widgetWithText(FButton, 'Buat akun'));
      await tester.tap(find.widgetWithText(FButton, 'Buat akun'));
      await tester.pumpAndSettle();
      expect(auth.calls, ['register:Ina Lewa|Tenun Ina|ina@contoh.test']);
      expect(container.read(sessionProvider).value?.isNewUser, isTrue);
    });

    testWidgets('mode gelap tanpa error', (tester) async {
      await pumpAuth(tester, const AuthScreen(), dark: true);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('lupa kata sandi: kirim kode → kode + sandi baru → masuk', (tester) async {
    final (container, auth, _) = await pumpAuth(tester, const ForgotPasswordScreen(initialEmail: 'ina@contoh.test'));
    await tester.tap(find.widgetWithText(FButton, 'Kirim kode'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kode 6 angka sudah kami kirim'), findsOneWidget);

    await tester.enterText(field('Kode 6 angka'), '12345');
    await tester.enterText(field('Kata sandi baru'), 'baru-12345');
    await tester.tap(find.widgetWithText(FButton, 'Simpan kata sandi baru'));
    await tester.pumpAndSettle();
    expect(find.text('Kode berisi 6 angka.'), findsOneWidget);

    await tester.enterText(field('Kode 6 angka'), '123456');
    await tester.tap(find.widgetWithText(FButton, 'Simpan kata sandi baru'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['forgot:ina@contoh.test', 'reset:ina@contoh.test|123456']);
    expect(container.read(sessionProvider).value, isNotNull);
  });

  test('authRedirect: pengguna baru → Hubungkan toko; lupa sandi boleh dibuka tanpa masuk', () {
    expect(authRedirect(loading: false, loggedIn: false, location: AppRoutes.forgotPassword), isNull);
    expect(authRedirect(loading: false, loggedIn: true, newUser: true, location: AppRoutes.login), AppRoutes.onboarding);
    expect(authRedirect(loading: false, loggedIn: true, newUser: true, location: AppRoutes.onboarding), isNull);
    expect(authRedirect(loading: false, loggedIn: true, location: AppRoutes.onboarding), AppRoutes.chat);
    expect(authRedirect(loading: false, loggedIn: true, location: AppRoutes.forgotPassword), AppRoutes.chat);
  });

  test('Session.fromLogin membaca isNewUser; tidak ikut disimpan', () {
    final s = Session.fromLogin({'token': 't', 'expiresIn': 60, 'user': {'id': 'u', 'name': 'A'}, 'isNewUser': true});
    expect(s.isNewUser, isTrue);
    expect(Session.decode(s.encode())!.isNewUser, isFalse);
  });

}
