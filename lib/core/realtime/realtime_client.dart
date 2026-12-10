import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../utils/json.dart';
import 'sse_parser.dart';

/// Event real-time dari backend (`GET /events`, lihat docs/api.md bagian
/// "Real-time (SSE)").
class RealtimeEvent {
  const RealtimeEvent({required this.id, required this.type, required this.payload});

  /// String angka yang terus naik; dikirim balik sebagai Last-Event-ID.
  final String id;

  /// order.created / approval.created / approval.decided / agent.step / alert.created.
  final String type;
  final Object? payload;

  static RealtimeEvent? fromJson(Json json) {
    final id = readString(json, 'id');
    final type = readString(json, 'type');
    if (id == null || type == null) return null;
    return RealtimeEvent(id: id, type: type, payload: json['payload']);
  }
}

enum RealtimeStatus { connecting, connected, polling, offline }

/// Klien SSE dengan sambung ulang otomatis.
///
/// - Server menutup stream tiap ±4,5 menit (batas fungsi Vercel), jadi klien
///   langsung menyambung lagi dengan `Last-Event-ID` sehingga tidak ada event
///   yang terlewat.
/// - Bila SSE gagal 2× berturut-turut, pindah ke polling `GET /events/poll`
///   tiap 5 detik selama 1 menit, lalu mencoba SSE lagi (AGENTS.md §9.4).
/// - 401 → berhenti (sesi habis; interceptor Dio sudah mengosongkan token).
class RealtimeClient {
  RealtimeClient({
    required this.dio,
    required this.onEvent,
    required this.onStatus,
    this.pollInterval = const Duration(seconds: 5),
    this.pollWindow = const Duration(minutes: 1),
    this.unavailableRetry = const Duration(minutes: 5),
  });

  final Dio dio;
  final void Function(RealtimeEvent event) onEvent;
  final void Function(RealtimeStatus status) onStatus;
  final Duration pollInterval;
  final Duration pollWindow;

  /// Jeda bila server tidak punya endpoint /events (404).
  final Duration unavailableRetry;

  /// Kursor event terakhir yang sudah diterima.
  String? lastEventId;

  var _generation = 0;
  var _running = false;
  CancelToken? _cancel;
  Completer<void>? _sleeping;

  bool get isRunning => _running;

  void start() {
    if (_running) return;
    _running = true;
    _loop(++_generation);
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _generation++;
    _cancel?.cancel();
    final sleeping = _sleeping;
    if (sleeping != null && !sleeping.isCompleted) sleeping.complete();
  }

  bool _active(int gen) => _running && gen == _generation;

  Future<void> _loop(int gen) async {
    var failures = 0;
    while (_active(gen)) {
      final result = await _streamOnce(gen);
      if (!_active(gen)) return;
      if (result == _Result.unauthorized) {
        stop();
        return;
      }
      if (result == _Result.unavailable) {
        // Server belum punya /events (versi lama): jangan membebani, coba lagi nanti.
        await _sleep(gen, unavailableRetry);
        continue;
      }
      failures = result == _Result.connected ? 0 : failures + 1;
      if (failures >= 2) {
        await _pollFor(gen);
        failures = 1; // setelah polling, coba SSE sekali lagi
        continue;
      }
      // Ditutup server secara normal → sambung lagi segera; gagal → jeda bertahap.
      await _sleep(gen, result == _Result.connected ? const Duration(seconds: 1) : Duration(seconds: 3 * failures));
    }
  }

  Future<_Result> _streamOnce(int gen) async {
    var connected = false;
    final cancel = _cancel = CancelToken();
    try {
      onStatus(RealtimeStatus.connecting);
      final response = await dio.get<ResponseBody>(
        '/events',
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.stream,
          // Server mengirim ": ping" tiap 15 detik; 45 detik tanpa data = putus.
          receiveTimeout: const Duration(seconds: 45),
          headers: {
            'Accept': 'text/event-stream',
            'Last-Event-ID': ?lastEventId,
          },
        ),
      );
      final body = response.data;
      if (body == null) return _Result.failed;
      connected = true;
      onStatus(RealtimeStatus.connected);
      final parser = SseParser();
      await for (final chunk in body.stream.cast<List<int>>().transform(utf8.decoder)) {
        if (!_active(gen)) break;
        for (final e in parser.add(chunk)) {
          _dispatch(e.id, e.data);
        }
      }
      return _Result.connected;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) return _Result.unauthorized;
      if (e.response?.statusCode == 404) return _Result.unavailable;
      if (!connected && _isNetwork(e)) onStatus(RealtimeStatus.offline);
      return connected ? _Result.connected : _Result.failed;
    } catch (_) {
      return connected ? _Result.connected : _Result.failed;
    }
  }

  Future<void> _pollFor(int gen) async {
    final until = DateTime.now().add(pollWindow);
    while (_active(gen) && DateTime.now().isBefore(until)) {
      try {
        final response = await dio.get<Object?>(
          '/events/poll',
          queryParameters: {'after': ?lastEventId},
          cancelToken: _cancel = CancelToken(),
        );
        final data = asJson(asJson(response.data)['data']);
        for (final e in asJsonList(data['events'])) {
          _dispatch(readString(e, 'id'), jsonEncode(e));
        }
        lastEventId = readString(data, 'lastEventId') ?? lastEventId;
        onStatus(RealtimeStatus.polling);
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) {
          stop();
          return;
        }
        if (_isNetwork(e)) onStatus(RealtimeStatus.offline);
      } catch (_) {}
      await _sleep(gen, pollInterval);
    }
  }

  void _dispatch(String? id, String data) {
    Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      return;
    }
    final event = RealtimeEvent.fromJson(asJson(decoded));
    if (event == null) return;
    lastEventId = id ?? event.id;
    try {
      onEvent(event);
    } catch (_) {
      // Satu event yang gagal diproses tidak boleh memutus stream.
    }
  }

  Future<void> _sleep(int gen, Duration duration) async {
    if (!_active(gen)) return;
    final completer = _sleeping = Completer<void>();
    final timer = Timer(duration, () {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
    timer.cancel();
  }

  static bool _isNetwork(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.receiveTimeout;
}

enum _Result { connected, failed, unauthorized, unavailable }
