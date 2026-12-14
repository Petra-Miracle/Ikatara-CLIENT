import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/config.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/core/network/api_client.dart';
import 'package:ikatara/core/network/api_exception.dart';
import 'package:ikatara/features/chat/data/chat_repository.dart';
import 'package:ikatara/features/chat/presentation/chat_screen.dart';

/// ApiClient palsu: mencatat batas waktu yang diminta lalu gagal habis waktu.
class _TimeoutApi extends ApiClient {
  _TimeoutApi() : super(Dio());

  final seen = <Duration?>[];

  @override
  Future<T> post<T>(String path, {Object? body, Duration? receiveTimeout, required T Function(Object? data) parse}) async {
    seen.add(receiveTimeout);
    throw ApiException.fromDio(DioException(requestOptions: RequestOptions(path: path), type: DioExceptionType.receiveTimeout));
  }
}

void main() {
  test('POST /chat menunggu 90 detik; habis waktu → pesan asisten sibuk, bukan koneksi', () async {
    final api = _TimeoutApi();
    await expectLater(
      ChatRepository(api).send('Halo'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'TIMEOUT')
          .having((e) => e.message, 'message', ChatRepository.agentBusyMessage)),
    );
    expect(api.seen, [AppConfig.agentReceiveTimeout]);
  });

  testWidgets('status kerja berganti setelah 10 detik', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: WorkingStatus())));
    expect(find.text(WorkingStatus.workingText), findsOneWidget);
    await tester.pump(WorkingStatus.slowAfter);
    expect(find.text(WorkingStatus.slowText), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
