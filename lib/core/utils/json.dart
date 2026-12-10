/// Pembaca JSON yang toleran: field hilang / tipe salah → null, tidak crash.
/// Respons backend dianggap data luar; aplikasi tidak boleh mati karena satu
/// field berubah (AGENTS.md §11.1 butir 5).
library;

typedef Json = Map<String, dynamic>;

Json asJson(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((k, v) => MapEntry('$k', v));
  return const {};
}

List<Json> asJsonList(Object? value) => value is List ? [for (final v in value) if (v is Map) asJson(v)] : const [];

String? readString(Json json, String key) {
  final v = json[key];
  return v is String ? v : null;
}

int? readInt(Json json, String key) {
  final v = json[key];
  if (v is int) return v;
  if (v is num) return v.round();
  return null;
}

double? readDouble(Json json, String key) {
  final v = json[key];
  return v is num ? v.toDouble() : null;
}

bool readBool(Json json, String key, {bool fallback = false}) {
  final v = json[key];
  return v is bool ? v : fallback;
}

DateTime? readDate(Json json, String key) {
  final v = json[key];
  return v is String ? DateTime.tryParse(v)?.toLocal() : null;
}

List<String> readStrings(Json json, String key) {
  final v = json[key];
  return v is List ? [for (final s in v) if (s is String) s] : const [];
}
