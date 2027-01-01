import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json.dart';
import 'session.dart';

/// Tempat menyimpan sesi. Diabstraksi supaya test tidak butuh plugin native.
abstract class SessionStorage {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear();
}

/// Android: dienkripsi dengan kunci di Android Keystore.
class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const _key = 'ikatara.session';

  /// Kunci lama (ejaan "Ikatera"); dipindahkan sekali supaya pengguna tidak logout.
  static const _legacyKey = 'ikatera.session';

  @override
  Future<Session?> read() async {
    final current = await _storage.read(key: _key);
    if (current != null) return Session.decode(current);
    final legacy = await _storage.read(key: _legacyKey);
    if (legacy == null) return null;
    await _storage.write(key: _key, value: legacy);
    await _storage.delete(key: _legacyKey);
    return Session.decode(legacy);
  }

  @override
  Future<void> write(Session session) => _storage.write(key: _key, value: session.encode());

  @override
  Future<void> clear() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _legacyKey);
  }
}

/// Untuk test.
class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this.session]);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

final sessionStorageProvider = Provider<SessionStorage>((ref) => const SecureSessionStorage());

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  /// `POST /auth/login`. Gagal → [ApiException] dengan pesan dari server
  /// (mis. "Email atau kata sandi salah.").
  Future<Session> login(String email, String password) => _session('/auth/login', {'email': email.trim(), 'password': password});

  /// `POST /auth/register`: akun baru + 3 toko simulasi kosong.
  Future<Session> register({required String name, required String storeName, required String email, required String password}) =>
      _session('/auth/register', {'name': name.trim(), 'storeName': storeName.trim(), 'email': email.trim(), 'password': password});


  /// `POST /auth/google`: token diperiksa server ke Google.
  Future<Session> googleLogin(String idToken) => _session('/auth/google', {'idToken': idToken});

  /// `POST /auth/facebook`: token diperiksa server ke Graph API Facebook.
  Future<Session> facebookLogin(String accessToken) => _session('/auth/facebook', {'accessToken': accessToken});

  /// `POST /auth/password/forgot` → pesan dari server (sama, ada akun atau tidak).
  Future<String> requestPasswordReset(String email) => _api.post(
        '/auth/password/forgot',
        body: {'email': email.trim()},
        parse: (data) => readString(asJson(data), 'message') ?? 'Kode sudah dikirim ke email kamu.',
      );

  /// `POST /auth/password/reset` → langsung masuk dengan kata sandi baru.
  Future<Session> resetPassword({required String email, required String code, required String password}) =>
      _session('/auth/password/reset', {'email': email.trim(), 'code': code.trim(), 'password': password});

  Future<Session> _session(String path, Map<String, Object?> body) =>
      _api.post(path, body: body, parse: (data) => Session.fromLogin(asJson(data)));
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));
