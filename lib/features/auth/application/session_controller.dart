import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../data/facebook_auth.dart';
import '../data/google_auth.dart';
import '../data/session.dart';

/// Sesi login. `null` = belum masuk → router mengarahkan ke layar Masuk.
///
/// Token juga disalin ke [authTokenProvider] (dipakai interceptor Dio). Bila
/// server membalas 401, interceptor mengosongkan token; controller ini lalu
/// menghapus sesi tersimpan sehingga penjual diminta masuk lagi.
class SessionController extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() async {
    ref.listen<String?>(authTokenProvider, (previous, next) {
      if (previous != null && next == null && state.value != null) _forget();
    });

    final storage = ref.read(sessionStorageProvider);
    Session? saved;
    try {
      saved = await storage.read();
    } catch (_) {
      saved = null; // penyimpanan rusak → minta masuk lagi
    }
    if (saved == null || saved.isExpired(DateTime.now())) {
      await _safeClear(storage);
      return null;
    }
    ref.read(authTokenProvider.notifier).set(saved.token);
    return saved;
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Semua metode melempar [ApiException] bila gagal; layar menampilkan pesannya.
  ///
  /// [remember] = "Ingat saya": true → token disimpan terenkripsi di perangkat;
  /// false → hanya di memori, hilang saat aplikasi ditutup.
  Future<void> login(String email, String password, {bool remember = true}) async =>
      _start(await _repo.login(email, password), remember: remember);

  Future<void> register({required String name, required String storeName, required String email, required String password}) async =>
      _start(await _repo.register(name: name, storeName: storeName, email: email, password: password), remember: true);


  /// false = penjual menutup pemilih akun Google (bukan kesalahan).
  Future<bool> googleLogin({bool remember = true}) async {
    final idToken = await ref.read(googleAuthProvider).idToken();
    if (idToken == null) return false;
    await _start(await _repo.googleLogin(idToken), remember: remember);
    return true;
  }

  /// false = penjual membatalkan Facebook Login (bukan kesalahan).
  Future<bool> facebookLogin({bool remember = true}) async {
    final accessToken = await ref.read(facebookAuthProvider).accessToken();
    if (accessToken == null) return false;
    await _start(await _repo.facebookLogin(accessToken), remember: remember);
    return true;
  }

  Future<void> resetPassword({required String email, required String code, required String password}) async =>
      _start(await _repo.resetPassword(email: email, code: code, password: password), remember: true);

  /// Setelah layar "Hubungkan toko" → router membuka room chat.
  void finishOnboarding() {
    final current = state.value;
    if (current != null && current.isNewUser) state = AsyncData(current.withoutNewUserFlag());
  }

  Future<void> _start(Session session, {required bool remember}) async {
    final storage = ref.read(sessionStorageProvider);
    if (remember) {
      await storage.write(session);
    } else {
      await _safeClear(storage);
    }
    ref.read(authTokenProvider.notifier).set(session.token);
    state = AsyncData(session);
  }

  Future<void> logout() async {
    ref.read(authTokenProvider.notifier).set(null);
    await _forget();
  }

  Future<void> _forget() async {
    state = const AsyncData(null);
    await _safeClear(ref.read(sessionStorageProvider));
  }

  static Future<void> _safeClear(SessionStorage storage) async {
    try {
      await storage.clear();
    } catch (_) {}
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session?>(SessionController.new);

/// Penjual yang sedang masuk (null saat belum masuk / masih memuat).
final currentUserProvider = Provider<SessionUser?>((ref) => ref.watch(sessionProvider).value?.user);
