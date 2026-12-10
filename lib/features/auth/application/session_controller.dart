import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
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

  /// Melempar [ApiException] bila gagal; layar Masuk menampilkan pesannya.
  Future<void> login(String email, String password) async {
    final session = await ref.read(authRepositoryProvider).login(email, password);
    await ref.read(sessionStorageProvider).write(session);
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
