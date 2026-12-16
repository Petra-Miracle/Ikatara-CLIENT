import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Ucapan → teks untuk kolom chat. Diabstraksi supaya test tidak butuh plugin.
abstract class SpeechInput {
  /// Mulai mendengarkan. [onText] dipanggil tiap teks bertambah; [onDone]
  /// sekali di akhir, dengan pesan bila gagal (null = selesai biasa).
  Future<void> start({required void Function(String text) onText, required void Function(String? error) onDone});

  Future<void> stop();
}

/// Memakai pengenal suara bawaan HP. Rekaman tidak disimpan aplikasi.
class DeviceSpeechInput implements SpeechInput {
  final _speech = SpeechToText();
  void Function(String? error)? _onDone;

  void _finish(String? error) {
    final done = _onDone;
    _onDone = null;
    done?.call(error);
  }

  @override
  Future<void> start({required void Function(String text) onText, required void Function(String? error) onDone}) async {
    _onDone = onDone;
    try {
      // Izin mikrofon diminta di sini saat pertama kali dipakai.
      final ready = await _speech.initialize(
        onError: (e) => _finish(speechErrorText(e.errorMsg)),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus) _finish(null);
        },
      );
      if (!ready) {
        _finish(await _speech.hasPermission
            ? 'HP ini belum punya pengenal suara.'
            : 'Izinkan mikrofon untuk Ikatera di Setelan HP.');
        return;
      }
      await _speech.listen(
        onResult: (result) => onText(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          localeId: 'id_ID',
          cancelOnError: true,
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } on PlatformException {
      _finish('Mikrofon belum bisa dipakai. Coba lagi.');
    } on ListenFailedException {
      _finish('Mikrofon belum bisa dipakai. Coba lagi.');
    }
  }

  @override
  Future<void> stop() => _speech.stop();
}

/// Kode error pengenal suara Android → kalimat awam.
String speechErrorText(String code) => switch (code) {
      'error_no_match' || 'error_speech_timeout' => 'Suara tidak terdengar. Coba lagi.',
      'error_network' || 'error_network_timeout' || 'error_server' || 'error_server_disconnected' =>
        'Butuh internet untuk mengenali suara.',
      'error_permission' => 'Izinkan mikrofon untuk Ikatera di Setelan HP.',
      'error_language_not_supported' || 'error_language_unavailable' =>
        'Bahasa Indonesia belum terpasang di pengenal suara HP.',
      _ => 'Mikrofon belum bisa dipakai. Coba lagi.',
    };

final speechInputProvider = Provider<SpeechInput>((ref) => DeviceSpeechInput());
