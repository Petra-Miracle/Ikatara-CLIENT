import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/forui.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../../../core/widgets/ik_layout.dart';
import '../../../approvals/application/approvals_controller.dart';
import '../../../auth/application/session_controller.dart';
import '../../../stores/data/account_repository.dart';
import '../../application/chat_controller.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Side drawer (menggantikan bottom navigation, AGENTS.md §11.1 butir 3).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final pendingApprovals = ref.watch(pendingApprovalCountProvider);
    final quota = ref.watch(agentQuotaProvider).value;
    final user = ref.watch(currentUserProvider);
    final conversations = ref.watch(conversationsProvider).value ?? const [];
    final activeId = ref.watch(chatControllerProvider.select((s) => s.conversationId));

    void go(String route) {
      Navigator.of(context).pop();
      context.push(route);
    }

    Widget section(String label) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary)),
        );

    // Baris menu = FItem Forui (tinggi item 48dp dari tema).
    Widget item(IconData icon, String label, String route, {int badge = 0}) => FItem(
          prefix: Icon(icon, size: 22, color: c.textPrimary),
          title: Text(label, style: TextStyle(fontSize: 16, color: c.textPrimary)),
          suffix: badge > 0
              ? FBadge(
                  style: .delta(
                    decoration: .value(
                      BoxDecoration(color: c.riskMedium, borderRadius: BorderRadius.circular(AppRadius.pill)),
                    ),
                    labelTextStyle: .value(TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.surface)),
                  ),
                  child: Text('$badge'),
                )
              : null,
          onPress: () => go(route),
        );

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const AgentAvatar(size: 28),
                  const SizedBox(width: 10),
                  Text('Ikatera', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                child: IkButton(
                  onPressed: () {
                    ref.read(chatControllerProvider.notifier).newConversation();
                    Navigator.of(context).pop();
                  },
                  icon: FLucideIcons.plus,
                  child: const Text('Percakapan baru'),
                ),
              ),
            ),
            if (quota != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  '${quota.remaining} pertanyaan tersisa hari ini',
                  style: TextStyle(fontSize: 14, color: c.textSecondary),
                ),
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  item(FLucideIcons.chartColumn, 'Ringkasan', AppRoutes.dashboard),
                  item(FLucideIcons.hand, 'Persetujuan', AppRoutes.approvals, badge: pendingApprovals),
                  item(FLucideIcons.factory, 'Rencana produksi', AppRoutes.production),
                  item(FLucideIcons.package, 'Draf produk', AppRoutes.listingDrafts),
                  item(FLucideIcons.shieldCheck, 'Aturan toko', AppRoutes.storeRules),
                  item(FLucideIcons.history, 'Riwayat aktivitas', AppRoutes.activityLog),
                  item(FLucideIcons.store, 'Toko terhubung', AppRoutes.stores),
                  if (conversations.isNotEmpty) section('Percakapan'),
                  IkLimitedList(
                    limit: 5,
                    children: [
                      for (final conv in conversations)
                        FItem(
                          selected: conv.id == activeId,
                          prefix: Icon(FLucideIcons.messageSquare, size: 20, color: c.textSecondary),
                          title: Text(
                            conv.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14, color: c.textPrimary),
                          ),
                          onPress: () {
                            ref.read(chatControllerProvider.notifier).openConversation(conv.id);
                            Navigator.of(context).pop();
                          },
                        ),
                    ],
                  ),
                  if (kDebugMode) ...[
                    section('Pengembang'),
                    item(FLucideIcons.layoutDashboard, 'Galeri kartu', AppRoutes.cardGallery),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            item(FLucideIcons.settings, 'Pengaturan', AppRoutes.settings),
            item(FLucideIcons.circleHelp, 'Bantuan', AppRoutes.help),
            if (user != null)
              FItem(
                prefix: FAvatar.raw(
                  style: .delta(backgroundColor: c.userBubble),
                  child: Text(user.initials, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
                ),
                title: Text(user.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary)),
                subtitle: Text(user.isDemo ? 'Akun demo' : user.email, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                suffix: IconButton(
                  tooltip: 'Keluar',
                  icon: Icon(FLucideIcons.logOut, color: c.textSecondary),
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref.read(sessionProvider.notifier).logout();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
