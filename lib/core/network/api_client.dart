import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';
import 'api_exception.dart';

/// Token JWT sesi saat ini (diisi fitur auth setelah login).
class AuthTokenNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? token) => state = token;
}

final authTokenProvider = NotifierProvider<AuthTokenNotifier, String?>(AuthTokenNotifier.new);

/// Satu instance Dio untuk seluruh aplikasi.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.receiveTimeout,
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = ref.read(authTokenProvider);
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) {
        // Token kedaluwarsa / tidak valid → kosongkan; sesi lalu meminta masuk lagi.
        final hadToken = error.requestOptions.headers.containsKey('Authorization');
        if (error.response?.statusCode == 401 && hadToken) {
          ref.read(authTokenProvider.notifier).set(null);
        }
        handler.next(error);
      },
    ),
  );
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));

/// Pembungkus tipis: membuka amplop `{ success, data }` dan melempar
/// [ApiException] dengan pesan ramah untuk semua kegagalan.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(String path, {Map<String, dynamic>? query, required T Function(Object? data) parse}) =>
      _send(() => _dio.get<Object?>(path, queryParameters: query), parse);

  Future<T> post<T>(String path, {Object? body, Duration? receiveTimeout, required T Function(Object? data) parse}) => _send(
        () => _dio.post<Object?>(path, data: body, options: receiveTimeout == null ? null : Options(receiveTimeout: receiveTimeout)),
        parse,
      );

  Future<T> patch<T>(String path, {Object? body, required T Function(Object? data) parse}) =>
      _send(() => _dio.patch<Object?>(path, data: body), parse);

  Future<T> put<T>(String path, {Object? body, required T Function(Object? data) parse}) =>
      _send(() => _dio.put<Object?>(path, data: body), parse);

  Future<T> delete<T>(String path, {required T Function(Object? data) parse}) =>
      _send(() => _dio.delete<Object?>(path), parse);

  Future<T> _send<T>(Future<Response<Object?>> Function() request, T Function(Object? data) parse) async {
    if (!AppConfig.hasApiBaseUrl) {
      throw const ApiException(
        code: 'CONFIG_ERROR',
        message: 'Alamat server belum diatur (API_BASE_URL).',
      );
    }
    try {
      final res = await request();
      final body = res.data;
      if (body is Map && body['success'] == true) return parse(body['data']);
      throw const ApiException(code: 'INTERNAL_ERROR', message: 'Respons server tidak dikenali.');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
