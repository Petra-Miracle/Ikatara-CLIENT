import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/widgets/ik_ui.dart';
import '../../../approvals/application/approvals_controller.dart';
import '../../application/alerts_controller.dart';
import '../../data/chat_models.dart';
import 'cards/insight_cards.dart';

/// Jumlah untuk badge lonceng: persetujuan menunggu + peringatan proaktif.
final notificationCountProvider = Provider<int>(
  (ref) => ref.watch(pendingApprovalCountProvider) + (ref.watch(alertsProvider).value?.length ?? 0),
);

/// Isi lonceng notifikasi: persetujuan yang menunggu + peringatan proaktif
/// agen (Alur 5). Peringatan tidak lagi tampil di room chat supaya chat
/// hanya berisi percakapan; ketuk peringatan = sheet tertutup dan kalimat
/// aksinya dikirim ke chat.
Future<void> showNotificationsSheet(
  BuildContext context, {
  required ValueChanged<ProactiveAlertItem> onAction,
  required ValueChanged<ProactiveAlertItem> onMute,
}) =>
    showIkSheet<void>(
      context: context,
      // Sheet Forui tidak punya Material; baris peringatan memakai InkWell.
      builder: (sheetContext) => Material(
        type: MaterialType.transparency,
        child: _NotificationsSheet(
        onAction: (alert) {
          Navigator.of(sheetContext).pop();
          onAction(alert);
        },
        onMute: onMute,
        onOpenApprovals: () {
          Navigator.of(sheetContext).pop();
          context.push(AppRoutes.approvals);
        },
        ),
      ),
    );

class _NotificationsSheet extends ConsumerWidget {
  const _NotificationsSheet({required this.onAction, required this.onMute, required this.onOpenApprovals});

  final ValueChanged<ProactiveAlertItem> onAction;
  final ValueChanged<ProactiveAlertItem> onMute;
  final VoidCallback onOpenApprovals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
    final pending = ref.watch(pendingApprovalCountProvider);
    final alerts = ref.watch(alertsProvider).value ?? const <ProactiveAlertItem>[];
    final label = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textSecondary);

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Notifikasi',
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.m, 0, AppSpacing.m, AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('Notifikasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.textPrimary)),
            ),
            const SizedBox(height: AppSpacing.m),
            // Persetujuan: satu baris ringkas menuju layar Persetujuan.
            Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.m),
                side: BorderSide(color: c.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onOpenApprovals,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: AppSpacing.s),
                    child: Row(
                      children: [
                        IkIconTile(icon: FLucideIcons.hand, color: c.riskMedium, size: 40),
                        const SizedBox(width: AppSpacing.s),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Persetujuan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary)),
                              Text(
                                pending == 0 ? 'Tidak ada yang menunggu' : '$pending menunggu persetujuanmu',
                                style: TextStyle(fontSize: 14, color: c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        ExcludeSemantics(child: Icon(FLucideIcons.chevronRight, size: 20, color: c.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            Text('Perlu kamu cek', style: label),
            const SizedBox(height: AppSpacing.s),
            if (alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
                child: Text(
                  'Belum ada. Ikatara akan memberi tahu di sini bila ada pesanan mendekati batas kirim, stok menipis, atau penjualan berubah.',
                  style: TextStyle(fontSize: 14, height: 1.45, color: c.textSecondary),
                ),
              )
            else
              ProactiveAlertsCard(
                data: ProactiveAlertsCardData(alerts: alerts),
                onAction: onAction,
                onMute: onMute,
              ),
          ],
        ),
      ),
    );
  }
}
