import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/json.dart';

/// Satu langkah agen yang dikirim backend lewat SSE `agent.step` dengan
/// `live: true`, yaitu selagi agen masih bekerja (sebelum jawaban POST /chat tiba).
class LiveAgentStep {
  const LiveAgentStep({required this.taskId, required this.index, required this.toolName, required this.status});

  final String taskId;
  final int index;
  final String toolName;

  /// SUCCESS / FAILED / WAITING_APPROVAL / SKIPPED / BLOCKED_BY_RULE.
  final String status;

  /// Payload event → langkah, atau null bila bukan langkah live / data kurang.
  static LiveAgentStep? fromEvent(Json payload) {
    if (!readBool(payload, 'live')) return null;
    final taskId = readString(payload, 'taskId');
    final index = readInt(payload, 'index');
    final toolName = readString(payload, 'toolName');
    if (taskId == null || index == null || toolName == null) return null;
    return LiveAgentStep(taskId: taskId, index: index, toolName: toolName, status: readString(payload, 'status') ?? 'SUCCESS');
  }
}

/// Langkah agen untuk jawaban yang sedang ditunggu. Dikosongkan setiap kali
/// penjual mengirim pesan baru dan saat jawabannya tiba. Hanya berisi data
/// nyata dari backend (AGENTS.md §11.2 butir 8: jangan mengarang langkah).
class LiveAgentStepsController extends Notifier<List<LiveAgentStep>> {
  @override
  List<LiveAgentStep> build() => const [];

  void clear() {
    if (state.isNotEmpty) state = const [];
  }

  void add(LiveAgentStep step) {
    // Satu jawaban = satu task; langkah dari task lain (mis. HP lain) diabaikan.
    if (state.isNotEmpty && state.first.taskId != step.taskId) return;
    if (state.any((s) => s.index == step.index)) return;
    state = [...state, step]..sort((a, b) => a.index.compareTo(b.index));
  }
}

final liveAgentStepsProvider =
    NotifierProvider<LiveAgentStepsController, List<LiveAgentStep>>(LiveAgentStepsController.new);
