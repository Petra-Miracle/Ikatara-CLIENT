import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// `GET /health`: satu-satunya endpoint backend yang dipakai di fase UI.
/// Bernilai true bila server menjawab sukses.
final serverHealthProvider = FutureProvider.autoDispose<bool>((ref) async {
  try {
    await ref.watch(apiClientProvider).get<Object?>('/health', parse: (d) => d);
    return true;
  } catch (_) {
    return false;
  }
});
