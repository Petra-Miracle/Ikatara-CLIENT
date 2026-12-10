import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../application/chat_controller.dart';
import '../../data/fixtures.dart';

/// Side drawer (menggantikan bottom navigation, AGENTS.md §11.1 butir 3).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key, this.pendingApprovals = 0});

  /// Jumlah persetujuan menunggu (badge).
  final int pendingApprovals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;

    void go(String route) {
      Navigator.of(context).pop();
      context.push(route);
    }

    Widget section(String label) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary)),
        );

    Widget item(IconData icon, String label, String route, {int badge = 0}) => ListTile(
          minTileHeight: 48,
          leading: Icon(icon, size: 22, color: c.textPrimary),
          title: Text(label, style: TextStyle(fontSize: 16, color: c.textPrimary)),
          trailing: badge > 0
              ? Badge(
                  label: Text('$badge', style: const TextStyle(fontSize: 14)),
                  backgroundColor: c.riskMedium,
                  textColor: c.surface,
                )
              : null,
          onTap: () => go(route),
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
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(chatControllerProvider.notifier).newConversation();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Percakapan baru'),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  section('Tokoku'),
                  item(LucideIcons.chartColumn, 'Ringkasan', AppRoutes.dashboard),
                  item(LucideIcons.hand, 'Persetujuan', AppRoutes.approvals, badge: pendingApprovals),
                  item(LucideIcons.factory, 'Rencana produksi', AppRoutes.production),
                  item(LucideIcons.shieldCheck, 'Aturan toko', AppRoutes.storeRules),
                  item(LucideIcons.history, 'Riwayat aktivitas', AppRoutes.activityLog),
                  item(LucideIcons.store, 'Toko terhubung', AppRoutes.stores),
                  item(LucideIcons.fileSpreadsheet, 'Unggah laporan', AppRoutes.imports),
                  section('Percakapan terakhir'),
                  for (final title in DemoFixtures.recentConversations)
                    ListTile(
                      minTileHeight: 48,
                      leading: Icon(LucideIcons.messageSquare, size: 20, color: c.textSecondary),
                      title: Text(title, style: TextStyle(fontSize: 14, color: c.textPrimary)),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  if (kDebugMode) ...[
                    section('Pengembang'),
                    item(LucideIcons.layoutDashboard, 'Galeri kartu', AppRoutes.cardGallery),
                  ],
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            item(LucideIcons.settings, 'Pengaturan', AppRoutes.settings),
            item(LucideIcons.circleHelp, 'Bantuan', AppRoutes.help),
            ListTile(
              minTileHeight: 56,
              leading: CircleAvatar(
                backgroundColor: c.userBubble,
                child: Text('MR', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
              ),
              title: Text(DemoFixtures.sellerName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary)),
              subtitle: Text('Akun demo', style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }
}
