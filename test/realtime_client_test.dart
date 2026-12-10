import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/realtime/realtime_client.dart';

/// Adapter HTTP palsu: mengembalikan respons berurutan, lalu menggantung.
class _FakeAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final responses = <ResponseBody>[];
  final _waiting = Completer<void>();

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    if (responses.isNotEmpty) return responses.removeAt(0);
    await Future.any([_waiting.future, ?cancelFuture]);
    throw DioException.requestCancelled(requestOptions: options, reason: 'selesai');
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _sse(String text) => ResponseBody(
      Stream.value(Uint8List.fromList(utf8.encode(text))),
      200,
      headers: {
        Headers.contentTypeHeader: ['text/event-stream'],
      },
    );

String _frame(int id, String type) =>
    'id: $id\nevent: $type\ndata: ${jsonEncode({'id': '$id', 'type': type, 'payload': {'n': id}})}\n\n';

void main() {
  test('menerima event, lalu menyambung ulang dengan Last-Event-ID terakhir', () async {
    final adapter = _FakeAdapter()..responses.add(_sse('retry: 3000\n: terhubung\n\n${_frame(11, 'order.created')}${_frame(12, 'approval.created')}'));
    final dio = Dio(BaseOptions(baseUrl: 'https://contoh.test'))..httpClientAdapter = adapter;
    final events = <RealtimeEvent>[];
    final statuses = <RealtimeStatus>[];
    final client = RealtimeClient(dio: dio, onEvent: events.add, onStatus: statuses.add);

    client.start();
    // Stream pertama selesai → jeda 1 detik → sambung ulang.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    client.stop();

    expect(events.map((e) => e.type), ['order.created', 'approval.created']);
    expect(events.first.payload, {'n': 11});
    expect(client.lastEventId, '12');
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.first.headers.containsKey('Last-Event-ID'), isFalse);
    expect(adapter.requests.last.headers['Last-Event-ID'], '12');
    expect(statuses, contains(RealtimeStatus.connected));
  });

  test('401 → berhenti (sesi habis), tidak mencoba terus', () async {
    final adapter = _FakeAdapter()
      ..responses.add(ResponseBody.fromString(
        '{"success":false,"error":{"code":"UNAUTHORIZED","message":"x"}}',
        401,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      ));
    final dio = Dio(BaseOptions(baseUrl: 'https://contoh.test'))..httpClientAdapter = adapter;
    final client = RealtimeClient(dio: dio, onEvent: (_) {}, onStatus: (_) {});

    client.start();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(client.isRunning, isFalse);
    expect(adapter.requests, hasLength(1));
  });
}
