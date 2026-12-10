import 'package:dio/dio.dart';

/// Error API yang sudah diterjemahkan ke pesan ramah.
/// `code` mengikuti tabel kode error di `docs/api.md` backend.
class ApiException implements Exception {
  const ApiException({required this.code, required this.message, this.statusCode});

  final String code;
  final String message;
  final int? statusCode;

  bool get isNetwork => code == 'NETWORK_ERROR' || code == 'TIMEOUT';

  /// Mengubah DioException menjadi pesan yang bisa langsung ditampilkan.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          code: 'TIMEOUT',
          message: 'Koneksi lambat. Periksa sinyal lalu coba lagi.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          code: 'NETWORK_ERROR',
          message: 'Tidak ada koneksi internet. Periksa sinyal lalu coba lagi.',
        );
      case DioExceptionType.badResponse:
        final data = e.response?.data;
        if (data is Map && data['error'] is Map) {
          final err = data['error'] as Map;
          return ApiException(
            code: (err['code'] as String?) ?? 'INTERNAL_ERROR',
            message: (err['message'] as String?) ?? _fallback,
            statusCode: e.response?.statusCode,
          );
        }
        return ApiException(code: 'INTERNAL_ERROR', message: _fallback, statusCode: e.response?.statusCode);
      case DioExceptionType.cancel:
        return const ApiException(code: 'CANCELLED', message: 'Permintaan dibatalkan.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(code: 'INTERNAL_ERROR', message: _fallback);
    }
  }

  static const _fallback = 'Terjadi kesalahan. Coba lagi sebentar lagi.';

  @override
  String toString() => 'ApiException($code): $message';
}
