import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/app/router.dart';
import 'package:ikatara/app/routes.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme_mode.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/auth/data/auth_repository.dart';
import 'package:ikatara/features/auth/data/session.dart';
import 'package:ikatara/features/auth/presentation/auth_screen.dart';
import 'package:ikatara/features/auth/presentation/forgot_password_screen.dart';
import 'package:ikatara/features/auth/presentation/widgets/social_button.dart';

import 'fakes.dart';

class FakeAuthRepository implements AuthRepository {
  final calls = <String>[];
  Object? failWith;
  var isNewUser = false;

  Session _session() => Session(
        token: 'tok',
        expiresAt: DateTime.now().add(const Duration(days: 7)),
        user: SessionUser(id: 'u9', name: 'Ina Lewa', email: 'ina@contoh.test', isDemo: false),
        isNewUser: isNewUser,
      );

  Future<Session> _answer(String call) async {
    calls.add(call);
    if (failWith != null) throw failWith!;
    return _session();
  }

  @override
  Future<Session> login(String email, String password) => _answer('login:$email');

  @override
  Future<Session> register({required String name, required String storeName, required String email, required String password}) =>
      _answer('register:$name|$storeName|$email');

  @override
  Future<Session> googleLogin(String idToken) => _answer('google:$idToken');

  @override
  Future<Session> facebookLogin(String accessToken) => _answer('facebook:$accessToken');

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
Future<(ProviderContainer, FakeAuthRepository, MemorySessionStorage)> pumpAuth(WidgetTester tester, Widget home, {bool dark = false, FakeGoogleAuth? google, FakeFacebookAuth? facebook}) async {
  tester.view.physicalSize = const Size(390 * 3, 1100 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // "Kurangi gerakan": animasi pindah form dilewati.
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final fakes = Fakes();
  if (google != null) fakes.google = google;
  if (facebook != null) fakes.facebook = facebook;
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
    testWidgets('pindah Masuk ↔ Daftar: judul & form berganti', (tester) async {
      await pumpAuth(tester, const AuthScreen());
      expect(find.text('Selamat datang'), findsOneWidget);
      expect(find.text('Belum punya akun?'), findsOneWidget);
      expect(find.widgetWithText(AuthPrimaryButton, 'Masuk'), findsOneWidget);

      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar gratis'), findsOneWidget);
      expect(find.text('Selamat datang'), findsNothing);
      expect(find.text('Sudah punya akun?'), findsOneWidget);
      expect(field('Nama toko'), findsOneWidget);

      await tester.tap(find.text('Masuk').first);
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang'), findsOneWidget);
    });

    testWidgets('validasi: field kosong → pesan error, hilang setelah diisi benar', (tester) async {
      final (_, auth, _) = await pumpAuth(tester, const AuthScreen());
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(field('Email'), 'bukan-email');
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Format email belum benar'), findsOneWidget);

      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'rahasia-123');
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Masuk'));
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
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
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

    testWidgets('Facebook: dibatalkan → tetap di layar; berhasil → masuk; berdampingan dengan Google', (tester) async {
      final facebook = FakeFacebookAuth(available: true)..token = null;
      final (container, auth, _) = await pumpAuth(tester, const AuthScreen(), google: FakeGoogleAuth(available: true), facebook: facebook);
      expect(find.text('atau masuk dengan'), findsOneWidget);
      expect(tester.getCenter(find.text('Google')).dy, tester.getCenter(find.text('Facebook')).dy);
      await tester.ensureVisible(find.text('Facebook'));
      await tester.tap(find.text('Facebook'));
      await tester.pumpAndSettle();
      expect(auth.calls, isEmpty);

      facebook.token = 'tok-f';
      await tester.tap(find.text('Facebook'));
      await tester.pumpAndSettle();
      expect(auth.calls, ['facebook:tok-f']);
      expect(container.read(sessionProvider).value, isNotNull);
    });

    testWidgets('tanpa tombol akun demo & panah; Google disembunyikan bila belum dikonfigurasi', (tester) async {
      await pumpAuth(tester, const AuthScreen());
      expect(find.text('Akun Demo'), findsNothing);
      expect(find.byIcon(FLucideIcons.arrowRight), findsNothing);
      expect(find.text('Google'), findsNothing);
      expect(find.text('Facebook'), findsNothing);
      expect(find.text('atau masuk dengan'), findsNothing);
    });

    testWidgets('daftar: sandi minimal 8 & persetujuan wajib; sukses → pengguna baru', (tester) async {
      final (container, auth, _) = await pumpAuth(tester, const AuthScreen(initialTab: 1));
      auth.isNewUser = true;
      await tester.enterText(field('Nama lengkap'), 'Ina Lewa');
      await tester.enterText(field('Nama toko'), 'Tenun Ina');
      await tester.enterText(field('Email'), 'ina@contoh.test');
      await tester.enterText(field('Kata sandi'), 'pendek');
      await tester.ensureVisible(find.widgetWithText(AuthPrimaryButton, 'Buat akun'));
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Buat akun'));
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
      expect(find.text('Centang persetujuan dulu.'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(field('Kata sandi'), 'rahasia-123');
      await tester.tap(find.byType(FCheckbox));
      await tester.ensureVisible(find.widgetWithText(AuthPrimaryButton, 'Buat akun'));
      await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Buat akun'));
      await tester.pumpAndSettle();
      expect(auth.calls, ['register:Ina Lewa|Tenun Ina|ina@contoh.test']);
      expect(container.read(sessionProvider).value?.isNewUser, isTrue);
    });

    testWidgets('tombol tema di kiri atas mengganti terang ↔ gelap', (tester) async {
      final (container, _, _) = await pumpAuth(tester, const AuthScreen());
      await tester.tap(find.byTooltip('Ganti ke mode gelap'));
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });

    test('kontras AA: teks di atas gradasi kepala & tombol, tautan di lembar', () {
      double ratio(Color a, Color b) {
        final (x, y) = (a.computeLuminance(), b.computeLuminance());
        return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
      }

      for (final c in [IkataraColors.light, IkataraColors.dark]) {
        final p = AuthPalette(c);
        for (final fg in [c.primary, c.textPrimary, c.textSecondary]) {
          expect(ratio(fg, c.surface), greaterThanOrEqualTo(4.5), reason: '$fg di atas lembar');
        }
        for (final bg in [...p.header.colors, ...p.button.colors]) {
          expect(ratio(c.onPrimary, bg), greaterThanOrEqualTo(4.5), reason: 'teks tombol di atas $bg');
        }
      }
    });

    testWidgets('mode gelap tanpa error', (tester) async {
      await pumpAuth(tester, const AuthScreen(), dark: true);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('lupa kata sandi: kirim kode → kode + sandi baru → masuk', (tester) async {
    final (container, auth, _) = await pumpAuth(tester, const ForgotPasswordScreen(initialEmail: 'ina@contoh.test'));
    await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Kirim kode'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kode 6 angka sudah kami kirim'), findsOneWidget);

    await tester.enterText(field('Kode 6 angka'), '12345');
    await tester.enterText(field('Kata sandi baru'), 'baru-12345');
    await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Simpan kata sandi baru'));
    await tester.pumpAndSettle();
    expect(find.text('Kode berisi 6 angka.'), findsOneWidget);

    await tester.enterText(field('Kode 6 angka'), '123456');
    await tester.tap(find.widgetWithText(AuthPrimaryButton, 'Simpan kata sandi baru'));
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
