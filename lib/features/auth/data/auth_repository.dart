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
  static const _key = 'ikatera.session';

  @override
  Future<Session?> read() async => Session.decode(await _storage.read(key: _key));

  @override
  Future<void> write(Session session) => _storage.write(key: _key, value: session.encode());

  @override
  Future<void> clear() => _storage.delete(key: _key);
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
  /// (mis. "Email atau password salah.").
  Future<Session> login(String email, String password) => _api.post(
        '/auth/login',
        body: {'email': email.trim(), 'password': password},
        parse: (data) => Session.fromLogin(asJson(data)),
      );
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiClientProvider)));
