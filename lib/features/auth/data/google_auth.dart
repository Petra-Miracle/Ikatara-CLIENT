import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../app/config.dart';
import '../../../core/network/api_exception.dart';

/// Pemilih akun Google. Diabstraksi supaya test tidak butuh plugin native.
abstract class GoogleAuth {
  /// false → tombol Google tidak ditampilkan.
  bool get available;

  /// ID token untuk `POST /auth/google`; null = penjual menutup pemilih akun.
  Future<String?> idToken();
}

class GoogleSignInAuth implements GoogleAuth {
  GoogleSignInAuth(this._serverClientId);

  final String _serverClientId;
  bool _ready = false;

  @override
  bool get available => _serverClientId.isNotEmpty;

  @override
  Future<String?> idToken() async {
    final google = GoogleSignIn.instance;
    try {
      // `initialize` hanya boleh sekali selama aplikasi hidup.
      if (!_ready) await google.initialize(serverClientId: _serverClientId);
      _ready = true;
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw _failed;
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw _failed;
    }
  }

  static const _failed = ApiException(
    code: 'GOOGLE_SIGN_IN_FAILED',
    message: 'Belum bisa masuk dengan Google. Coba lagi atau pakai email.',
  );
}

final googleAuthProvider = Provider<GoogleAuth>((ref) => GoogleSignInAuth(AppConfig.googleServerClientId));
