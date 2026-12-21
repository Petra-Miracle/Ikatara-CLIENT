import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/forui.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../../approvals/application/approvals_controller.dart';
import '../../../auth/application/session_controller.dart';
import '../../../stores/data/account_repository.dart';
import '../../application/chat_controller.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Side drawer (menggantikan bottom navigation, AGENTS.md §11.1 butir 3).
/// Dipasang di chat dan di setiap layar menu (dibuka dari ☰).
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key, this.current = AppRoutes.chat});

  /// Rute layar yang sedang terbuka: menu itu disorot, dan menu "Chat"
  /// muncul bila penjual sedang tidak di chat.
  final String current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final pendingApprovals = ref.watch(pendingApprovalCountProvider);
    final quota = ref.watch(agentQuotaProvider).value;
    final user = ref.watch(currentUserProvider);
    final conversations = ref.watch(conversationsProvider).value ?? const [];
    final activeId = ref.watch(chatControllerProvider.select((s) => s.conversationId));

    final onChat = current == AppRoutes.chat;

    // Layar menu adalah anak rute chat (lihat router.dart): go() selalu
    // menghasilkan tumpukan chat → layar menu, jadi riwayat tidak menumpuk dan
    // tombol kembali Android selalu kembali ke chat.
    void go(String route) {
      Navigator.of(context).pop();
      if (route != current) context.go(route);
    }

    /// Aksi percakapan (baru / buka) lalu tampilkan chat.
    void toChat(VoidCallback action) {
      action();
      Navigator.of(context).pop();
      if (!onChat) context.go(AppRoutes.chat);
    }

    Widget section(String label) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.l, AppSpacing.m, AppSpacing.xxs),
          child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary)),
        );

    // Baris menu = FItem Forui (tinggi item 48dp dari tema); ikon dalam kotak
    // netral supaya daftar mudah dipindai.
    Widget item(IconData icon, String label, String route, {int badge = 0}) => FItem(
          selected: route == current,
          prefix: IkIconTile(icon: icon, color: c.textSecondary),
          title: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary)),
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
                  onPressed: () => toChat(ref.read(chatControllerProvider.notifier).newConversation),
                  icon: FLucideIcons.plus,
                  child: const Text('Percakapan baru'),
                ),
              ),
            ),
            // Kuota dimuat ulang tiap drawer dibuka; AnimatedSize membuat menu
            // turun halus saat bar kuota muncul, bukan melompat.
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: quota == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.xxs, AppSpacing.m, AppSpacing.xs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sisa ${quota.remaining}/${quota.limit} pertanyaan hari ini',
                          style: TextStyle(fontSize: 14, color: c.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        ExcludeSemantics(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              value: quota.limit == 0 ? 0 : (quota.remaining / quota.limit).clamp(0.0, 1.0).toDouble(),
                              minHeight: 6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  section('Tokoku'),
                  if (!onChat) item(FLucideIcons.messageCircle, 'Chat', AppRoutes.chat),
                  item(FLucideIcons.chartColumn, 'Ringkasan', AppRoutes.dashboard),
                  item(FLucideIcons.hand, 'Persetujuan', AppRoutes.approvals, badge: pendingApprovals),
                  item(FLucideIcons.factory, 'Rencana produksi', AppRoutes.production),
                  item(FLucideIcons.shieldCheck, 'Aturan toko', AppRoutes.storeRules),
                  item(FLucideIcons.history, 'Riwayat aktivitas', AppRoutes.activityLog),
                  item(FLucideIcons.store, 'Toko terhubung', AppRoutes.stores),
                  item(FLucideIcons.fileSpreadsheet, 'Unggah laporan', AppRoutes.imports),
                  if (conversations.isNotEmpty) section('Percakapan terakhir'),
                  for (final conv in conversations.take(10))
                    FItem(
                      selected: onChat && conv.id == activeId,
                      prefix: IkIconTile(icon: FLucideIcons.messageSquare, color: c.textSecondary),
                      title: Text(
                        conv.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: c.textPrimary),
                      ),
                      onPress: () => toChat(() => ref.read(chatControllerProvider.notifier).openConversation(conv.id)),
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
