/// Satu event Server-Sent Events.
class SseEvent {
  const SseEvent({required this.event, required this.data, this.id});

  final String? id;

  /// Nama event (`event:`), default "message".
  final String event;
  final String data;
}

/// Parser SSE inkremental (spesifikasi WHATWG): potongan teks boleh terpotong
/// di mana saja; event dikirim saat baris kosong. Komentar (`: ping`) diabaikan.
class SseParser {
  String _buffer = '';
  String _event = '';
  String? _id;
  final _data = <String>[];

  /// Saran jeda sambung ulang dari server (`retry:`), dalam milidetik.
  int? retryMs;

  List<SseEvent> add(String chunk) {
    _buffer += chunk;
    final events = <SseEvent>[];
    while (true) {
      final newline = _buffer.indexOf('\n');
      if (newline < 0) break;
      var line = _buffer.substring(0, newline);
      _buffer = _buffer.substring(newline + 1);
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);

      if (line.isEmpty) {
        if (_data.isNotEmpty) {
          events.add(SseEvent(id: _id, event: _event.isEmpty ? 'message' : _event, data: _data.join('\n')));
        }
        _event = '';
        _id = null;
        _data.clear();
        continue;
      }
      if (line.startsWith(':')) continue;

      final colon = line.indexOf(':');
      final field = colon < 0 ? line : line.substring(0, colon);
      var value = colon < 0 ? '' : line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
      switch (field) {
        case 'event':
          _event = value;
        case 'data':
          _data.add(value);
        case 'id':
          if (!value.contains('\u0000')) _id = value;
        case 'retry':
          final ms = int.tryParse(value);
          if (ms != null) retryMs = ms;
      }
    }
    return events;
  }
}
