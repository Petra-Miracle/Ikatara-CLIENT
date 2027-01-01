import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/realtime/realtime_client.dart';
import '../core/utils/json.dart';
import '../features/approvals/application/approvals_controller.dart';
import '../features/auth/application/session_controller.dart';
import '../features/chat/application/alerts_controller.dart';
import '../features/chat/application/chat_controller.dart';
import '../features/chat/application/live_steps.dart';
import '../features/chat/data/chat_models.dart';
import 'config.dart';

/// Status koneksi real-time (untuk banner offline & debug).
class RealtimeStatusNotifier extends Notifier<RealtimeStatus?> {
  @override
  RealtimeStatus? build() => null;

  void set(RealtimeStatus status) => state = status;
}

final realtimeStatusProvider = NotifierProvider<RealtimeStatusNotifier, RealtimeStatus?>(RealtimeStatusNotifier.new);

/// Menyambungkan event SSE ke fitur-fitur aplikasi selama penjual masuk.
///
/// - Aktif hanya saat ada sesi dan API_BASE_URL diatur.
/// - Berhenti saat aplikasi ke latar belakang (hemat baterai & kuota),
///   menyambung lagi saat dibuka, dan melanjutkan dari Last-Event-ID.
/// Ditonton oleh root widget ([IkataraApp]).
final realtimeBridgeProvider = Provider<void>((ref) {
  final userId = ref.watch(currentUserProvider.select((u) => u?.id));
  if (userId == null || !AppConfig.hasApiBaseUrl) return;

  void handle(RealtimeEvent event) {
    switch (event.type) {
      case 'order.created':
        ref.read(chatControllerProvider.notifier).addOrderAlert(event.payload);
      case 'approval.created':
        ref.invalidate(pendingApprovalsProvider);
      case 'approval.decided':
        final payload = asJson(event.payload);
        final id = readString(payload, 'approvalId');
        final status = readString(payload, 'status');
        if (id != null && status != null) {
          ref.read(chatControllerProvider.notifier).applyApprovalStatus(id, status);
        }
        ref.invalidate(pendingApprovalsProvider);
      case 'alert.created':
        if (ProactiveAlertItem.fromJson(asJson(event.payload)) case final alert?) {
          ref.read(alertsProvider.notifier).addFromEvent(alert);
        }
      case 'agent.step':
        // Langkah live: tampil di animasi berpikir selagi jawaban ditunggu.
        // Langkah lengkap tetap datang di respons POST /chat.
        final payload = asJson(event.payload);
        final chat = ref.read(chatControllerProvider);
        final conversationId = readString(payload, 'conversationId');
        final sameConversation =
            chat.conversationId == null || conversationId == null || conversationId == chat.conversationId;
        if (chat.sending && sameConversation) {
          if (LiveAgentStep.fromEvent(payload) case final step?) {
            ref.read(liveAgentStepsProvider.notifier).add(step);
          }
        }
    }
  }

  final client = RealtimeClient(
    dio: ref.read(dioProvider),
    onEvent: handle,
    onStatus: (status) {
      ref.read(realtimeStatusProvider.notifier).set(status);
      if (status == RealtimeStatus.offline) {
        ref.read(offlineProvider.notifier).set(true);
      } else if (status == RealtimeStatus.connected || status == RealtimeStatus.polling) {
        ref.read(offlineProvider.notifier).set(false);
      }
    },
  );
  client.start();

  final lifecycle = AppLifecycleListener(onHide: client.stop, onShow: client.start);
  ref.onDispose(() {
    lifecycle.dispose();
    client.stop();
  });
});
