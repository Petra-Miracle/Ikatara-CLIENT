import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config.dart';
import '../../../core/network/api_exception.dart';

/// Facebook Login. Diabstraksi supaya test tidak butuh plugin native.
abstract class FacebookAuthGateway {
  /// false → tombol Facebook tidak ditampilkan.
  bool get available;

  /// Access token untuk `POST /auth/facebook`; null = penjual membatalkan.
  Future<String?> accessToken();
}

class FacebookLoginGateway implements FacebookAuthGateway {
  FacebookLoginGateway(this._appId);

  final String _appId;

  @override
  bool get available => _appId.isNotEmpty;

  @override
  Future<String?> accessToken() async {
    final LoginResult result;
    try {
      result = await FacebookAuth.instance.login(permissions: const ['public_profile', 'email']);
    } catch (_) {
      throw _failed;
    }
    switch (result.status) {
      case LoginStatus.success:
        final token = result.accessToken?.tokenString;
        if (token == null || token.isEmpty) throw _failed;
        return token;
      case LoginStatus.cancelled:
        return null;
      case LoginStatus.failed:
      case LoginStatus.operationInProgress:
        throw _failed;
    }
  }

  static const _failed = ApiException(
    code: 'FACEBOOK_SIGN_IN_FAILED',
    message: 'Belum bisa masuk dengan Facebook. Coba lagi atau pakai email.',
  );
}

final facebookAuthProvider = Provider<FacebookAuthGateway>((ref) => FacebookLoginGateway(AppConfig.facebookAppId));
