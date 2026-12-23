import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/forui.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../approvals/application/approvals_controller.dart';
import '../../../stores/data/account_repository.dart';
import '../../application/chat_controller.dart';
import '../../data/chat_repository.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Side drawer (menggantikan bottom navigation, AGENTS.md §11.1 butir 3).
/// Dipasang di chat dan di setiap layar menu (dibuka dari ☰).
///
/// Baris bawah: ⚙ Pengaturan · kolom "Cari" (menyaring judul percakapan) ·
/// tombol percakapan baru. Saat kolom cari berisi, daftar menu diganti hasil
/// pencarian. Pencarian hanya menurut judul: backend belum punya endpoint
/// pencarian isi pesan.
class AppDrawer extends ConsumerStatefulWidget {
  const AppDrawer({super.key, this.current = AppRoutes.chat});

  /// Rute layar yang sedang terbuka: menu itu disorot, dan menu "Chat"
  /// muncul bila penjual sedang tidak di chat.
  final String current;

  @override
  ConsumerState<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends ConsumerState<AppDrawer> {
  final _search = TextEditingController();

  String get _query => _search.text.trim().toLowerCase();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _onChat => widget.current == AppRoutes.chat;

  // Layar menu adalah anak rute chat (lihat router.dart): go() selalu
  // menghasilkan tumpukan chat → layar menu, jadi riwayat tidak menumpuk dan
  // tombol kembali Android selalu kembali ke chat.
  void _go(String route) {
    Navigator.of(context).pop();
    if (route != widget.current) context.go(route);
  }

  /// Aksi percakapan (baru / buka) lalu tampilkan chat.
  void _toChat(VoidCallback action) {
    action();
    Navigator.of(context).pop();
    if (!_onChat) context.go(AppRoutes.chat);
  }

  void _openConversation(String id) =>
      _toChat(() => ref.read(chatControllerProvider.notifier).openConversation(id));

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final quota = ref.watch(agentQuotaProvider).value;
    final conversations = ref.watch(conversationsProvider).value ?? const [];
    final searching = _query.isNotEmpty;

    return Drawer(
      // Keyboard (kolom cari) mendorong baris bawah ke atas.
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.m, AppSpacing.m, AppSpacing.xs),
                child: Row(
                  children: [
                    const AgentAvatar(size: 28),
                    const SizedBox(width: 10),
                    Text('Ikatara', style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
              ),
              // Kuota dimuat ulang tiap drawer dibuka; AnimatedSize membuat menu
              // turun halus saat bar kuota muncul, bukan melompat.
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: quota == null || searching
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
              Expanded(child: searching ? _results(conversations) : _menu(conversations)),
              Divider(height: 1, color: c.border),
              _bottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String label) {
    final c = context.ikatara;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.l, AppSpacing.m, AppSpacing.xxs),
      child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textSecondary)),
    );
  }

  // Baris menu = FItem Forui (tinggi item 48dp dari tema); ikon dalam kotak
  // netral supaya daftar mudah dipindai.
  Widget _item(IconData icon, String label, String route, {int badge = 0}) {
    final c = context.ikatara;
    return FItem(
      selected: route == widget.current,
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
      onPress: () => _go(route),
    );
  }

  Widget _conversationItem(ConversationSummary conv, {bool showDate = false}) {
    final c = context.ikatara;
    final activeId = ref.watch(chatControllerProvider.select((s) => s.conversationId));
    return FItem(
      selected: _onChat && conv.id == activeId,
      prefix: IkIconTile(icon: FLucideIcons.messageSquare, color: c.textSecondary),
      title: Text(
        conv.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 14, color: c.textPrimary),
      ),
      subtitle: showDate && conv.updatedAt != null
          ? Text(formatDayMonth(conv.updatedAt!), style: TextStyle(fontSize: 14, color: c.textSecondary))
          : null,
      onPress: () => _openConversation(conv.id),
    );
  }

  Widget _menu(List<ConversationSummary> conversations) {
    final pendingApprovals = ref.watch(pendingApprovalCountProvider);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _section('Tokoku'),
        if (!_onChat) _item(FLucideIcons.messageCircle, 'Chat', AppRoutes.chat),
        _item(FLucideIcons.chartColumn, 'Ringkasan', AppRoutes.dashboard),
        _item(FLucideIcons.hand, 'Persetujuan', AppRoutes.approvals, badge: pendingApprovals),
        _item(FLucideIcons.factory, 'Rencana produksi', AppRoutes.production),
        _item(FLucideIcons.package, 'Draf produk', AppRoutes.listingDrafts),
        _item(FLucideIcons.shieldCheck, 'Aturan toko', AppRoutes.storeRules),
        _item(FLucideIcons.history, 'Riwayat aktivitas', AppRoutes.activityLog),
        _item(FLucideIcons.store, 'Toko terhubung', AppRoutes.stores),
        _item(FLucideIcons.fileSpreadsheet, 'Unggah laporan', AppRoutes.imports),
        _item(FLucideIcons.circleHelp, 'Bantuan', AppRoutes.help),
        if (conversations.isNotEmpty) _section('Percakapan terakhir'),
        for (final conv in conversations.take(10)) _conversationItem(conv),
        if (kDebugMode) ...[
          _section('Pengembang'),
          _item(FLucideIcons.layoutDashboard, 'Galeri kartu', AppRoutes.cardGallery),
        ],
      ],
    );
  }

  /// Semua percakapan (bukan hanya 10 terakhir) yang judulnya memuat kata cari.
  Widget _results(List<ConversationSummary> conversations) {
    final q = _query;
    final found = [for (final conv in conversations) if (conv.title.toLowerCase().contains(q)) conv];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (found.isEmpty)
          const EmptyState(
            icon: FLucideIcons.searchX,
            title: 'Percakapan tidak ditemukan',
            subtitle: 'Coba kata lain.',
          )
        else ...[
          _section('Hasil pencarian'),
          for (final conv in found) _conversationItem(conv, showDate: true),
        ],
      ],
    );
  }

  Widget _bottomBar() {
    final c = context.ikatara;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      borderSide: BorderSide(color: c.border),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.s, AppSpacing.m, AppSpacing.s),
      child: Row(
        children: [
          _RoundButton(
            icon: FLucideIcons.settings,
            tooltip: 'Pengaturan',
            selected: widget.current == AppRoutes.settings,
            onPressed: () => _go(AppRoutes.settings),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Semantics(
              label: 'Cari percakapan',
              textField: true,
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: TextStyle(fontSize: 16, color: c.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Cari',
                  hintStyle: TextStyle(fontSize: 16, color: c.textSecondary),
                  filled: true,
                  fillColor: c.surfaceMuted,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: 14),
                  border: pill,
                  enabledBorder: pill,
                  focusedBorder: pill.copyWith(borderSide: BorderSide(color: c.primary, width: 1.5)),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: Icon(FLucideIcons.x, size: 18, color: c.textSecondary),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          _RoundButton(
            icon: FLucideIcons.squarePen,
            tooltip: 'Percakapan baru',
            filled: true,
            onPressed: () => _toChat(ref.read(chatControllerProvider.notifier).newConversation),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat 48dp di baris bawah drawer. [filled] = aksi utama (warna
/// primary); selain itu latar netral bergaris tepi.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool filled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final (Color bg, Color fg) = filled
        ? (c.primary, c.onPrimary)
        : selected
            ? (c.tint(c.primary), c.primary)
            : (c.surfaceMuted, c.textPrimary);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        minimumSize: const Size(48, 48),
        backgroundColor: bg,
        foregroundColor: fg,
        shape: CircleBorder(side: filled ? BorderSide.none : BorderSide(color: c.border)),
      ),
      icon: Icon(icon, size: 22, color: fg),
    );
  }
}
