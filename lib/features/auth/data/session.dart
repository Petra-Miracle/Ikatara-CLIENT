import 'dart:convert';

import '../../../core/utils/json.dart';

/// Penjual yang sedang masuk (dari `POST /auth/login` / `register` / `demo`).
class SessionUser {
  const SessionUser({required this.id, required this.name, required this.email, required this.isDemo});

  final String id;
  final String name;
  final String email;
  final bool isDemo;

  /// "Mama Ria" → "MR" (untuk avatar).
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory SessionUser.fromJson(Json json) => SessionUser(
        id: readString(json, 'id') ?? '',
        name: readString(json, 'name') ?? 'Penjual',
        email: readString(json, 'email') ?? '',
        isDemo: readBool(json, 'isDemo'),
      );

  Json toJson() => {'id': id, 'name': name, 'email': email, 'isDemo': isDemo};
}

/// Token JWT + kapan habis. Disimpan di penyimpanan aman perangkat.
class Session {
  const Session({required this.token, required this.expiresAt, required this.user, this.isNewUser = false});

  final String token;
  final DateTime expiresAt;
  final SessionUser user;

  /// true tepat setelah daftar → router membuka layar "Hubungkan toko". Tidak disimpan.
  final bool isNewUser;

  Session withoutNewUserFlag() => Session(token: token, expiresAt: expiresAt, user: user);

  /// Dianggap habis 1 menit lebih awal supaya tidak ada request yang ditolak di tengah jalan.
  bool isExpired(DateTime now) => !now.isBefore(expiresAt.subtract(const Duration(minutes: 1)));

  /// Dari respons login: `{ token, expiresIn (detik), user }`.
  factory Session.fromLogin(Json data, {DateTime? now}) {
    final token = readString(data, 'token');
    if (token == null || token.isEmpty) throw const FormatException('Token tidak ada di respons login.');
    final seconds = readInt(data, 'expiresIn') ?? 0;
    return Session(
      token: token,
      expiresAt: (now ?? DateTime.now()).add(Duration(seconds: seconds)),
      user: SessionUser.fromJson(asJson(data['user'])),
      isNewUser: readBool(data, 'isNewUser'),
    );
  }

  String encode() => jsonEncode({'token': token, 'expiresAt': expiresAt.toUtc().toIso8601String(), 'user': user.toJson()});

  static Session? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = asJson(jsonDecode(raw));
      final token = readString(json, 'token');
      final expiresAt = readDate(json, 'expiresAt');
      if (token == null || expiresAt == null) return null;
      return Session(token: token, expiresAt: expiresAt, user: SessionUser.fromJson(asJson(json['user'])));
    } on FormatException {
      return null;
    }
  }
}
