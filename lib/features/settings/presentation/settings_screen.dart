import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/health.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../auth/application/session_controller.dart';
import '../../chat/application/alerts_controller.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/data/chat_models.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/widgets/app_drawer.dart';
import '../../activity_log/application/activity_controller.dart';
import '../../approvals/application/approvals_controller.dart';
import '../../listing_drafts/data/listing_drafts_repository.dart';
import '../../store_rules/application/store_rules_controller.dart';
import '../../stores/data/account_repository.dart';

/// Pengaturan: akun, tema, jenis peringatan, dan status koneksi ke Ikatara.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
    final mode = ref.watch(themeModeProvider);
    final health = ref.watch(serverHealthProvider);
    final user = ref.watch(currentUserProvider);

    // Status selalu ikon + teks + warna (tidak hanya warna).
    final (IconData statusIcon, Color statusColor, String statusText) = switch (health) {
      AsyncData(value: true) => (FLucideIcons.circleCheckBig, c.riskLow, 'Tersambung'),
      AsyncData() || AsyncError() => (FLucideIcons.wifiOff, c.riskHigh, 'Tidak tersambung'),
      _ => (FLucideIcons.loaderCircle, c.textSecondary, 'Memeriksa...'),
    };

    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.settings),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Pengaturan')),
      body: ListView(
        padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
        children: [
          // Akun (baris akun tidak lagi di drawer, jadi tampil paling atas).
          _Section(
            icon: FLucideIcons.circleUser,
            title: 'Akun',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    FAvatar.raw(
                      size: 48,
                      style: .delta(backgroundColor: c.userBubble),
                      child: Text(
                        user?.initials ?? '?',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? '-',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
                          ),
                          if (user?.email case final email? when email.isNotEmpty)
                            Text(email, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                          if (user?.isDemo ?? false) ...[
                            const SizedBox(height: AppSpacing.xxs),
                            IkBadge(icon: FLucideIcons.flaskConical, label: 'Akun demo', fg: c.secondary),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.m),
                IkButton(
                  variant: IkButtonVariant.outline,
                  onPressed: () => ref.read(sessionProvider.notifier).logout(),
                  icon: FLucideIcons.logOut,
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          _Section(
            icon: FLucideIcons.palette,
            title: 'Tampilan',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pilihan tema = FRadio Forui, satu baris per pilihan (target sentuh ≥48dp).
                for (final (value, label, icon) in const [
                  (ThemeMode.system, 'Ikuti HP', FLucideIcons.smartphone),
                  (ThemeMode.light, 'Terang', FLucideIcons.sun),
                  (ThemeMode.dark, 'Gelap', FLucideIcons.moon),
                ])
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: IkButton.minHeight),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            inMutuallyExclusiveGroup: true,
                            child: FRadio(
                              value: mode == value,
                              label: Text(label),
                              onChange: (_) => ref.read(themeModeProvider.notifier).set(value),
                            ),
                          ),
                        ),
                        ExcludeSemantics(child: Icon(icon, size: 20, color: c.textSecondary)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const _AlertSettings(),
          if (user?.isDemo ?? false) const _DemoResetSection(),
          const SizedBox(height: AppSpacing.m),
          // "Koneksi", bukan "Server": istilah teknis tidak tampil ke penjual (AGENTS.md §11.1).
          _Section(
            icon: FLucideIcons.wifi,
            title: 'Koneksi',
            child: Row(
              children: [
                Icon(statusIcon, size: 20, color: statusColor),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    statusText,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
                  ),
                ),
                IconButton(
                  tooltip: 'Periksa ulang',
                  icon: Icon(FLucideIcons.refreshCw, color: c.textSecondary),
                  onPressed: () => ref.invalidate(serverHealthProvider),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Peringatan proaktif yang boleh dikirim agen (Alur 5 butir 3).
class _AlertSettings extends ConsumerWidget {
  const _AlertSettings();

  static const _rows = [
    (ProactiveAlertKind.shippingDeadline, FLucideIcons.clock, 'Batas kirim'),
    (ProactiveAlertKind.lowStock, FLucideIcons.package, 'Stok menipis'),
    (ProactiveAlertKind.salesAnomaly, FLucideIcons.trendingDown, 'Penjualan berubah'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
    // Gagal dimuat (mis. offline) → bagian ini disembunyikan, bukan sakelar yang salah.
    final muted = ref.watch(mutedAlertsProvider).value;
    if (muted == null) return const SizedBox.shrink();

    Future<void> set(ProactiveAlertKind kind, bool enabled) async {
      try {
        await ref.read(mutedAlertsProvider.notifier).setEnabled(kind, enabled);
      } catch (e) {
        if (context.mounted) showIkToast(context, e is ApiException ? e.message : 'Belum tersimpan. Coba lagi.', error: true);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.m),
      child: _Section(
        icon: FLucideIcons.bell,
        title: 'Peringatan',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (kind, icon, label) in _rows)
              Semantics(
                toggled: !muted.contains(kind),
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => set(kind, muted.contains(kind)),
                  borderRadius: BorderRadius.circular(AppRadius.s),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: IkButton.minHeight),
                    child: Row(
                      children: [
                        Icon(icon, size: 20, color: c.textSecondary),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary)),
                        ),
                        FSwitch(value: !muted.contains(kind), onChange: (v) => set(kind, v)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu bagian: IkIconTile + judul, lalu isi.
class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child});

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => IkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IkIconTile(icon: icon),
                const SizedBox(width: AppSpacing.s),
                Flexible(
                  child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            child,
          ],
        ),
      );
}

/// Akun demo dipakai bersama tim & juri. Setelah uji coba, data (percakapan,
/// pesanan simulasi, persetujuan, riwayat) bisa dikembalikan ke kondisi awal.
class _DemoResetSection extends ConsumerStatefulWidget {
  const _DemoResetSection();

  @override
  ConsumerState<_DemoResetSection> createState() => _DemoResetSectionState();
}

class _DemoResetSectionState extends ConsumerState<_DemoResetSection> {
  bool _busy = false;

  Future<void> _reset() async {
    final c = context.ikatara;
    final ok = await showIkDialog<bool>(
      context: context,
      icon: FLucideIcons.rotateCcw,
      iconColor: c.riskHigh,
      title: 'Kembalikan data demo?',
      body: Text(
        'Semua percakapan, pesanan simulasi, persetujuan, dan riwayat di akun demo dihapus, '
        'lalu diisi ulang seperti semula. HP lain yang memakai akun demo ikut berubah.',
        style: TextStyle(fontSize: 15, height: 1.45, color: c.textPrimary),
      ),
      actions: (dialog) => [
        IkButton(
          variant: IkButtonVariant.outline,
          onPressed: () => Navigator.of(dialog).pop(false),
          child: const Text('Batal'),
        ),
        IkButton(
          variant: IkButtonVariant.destructive,
          onPressed: () => Navigator.of(dialog).pop(true),
          child: const Text('Ya, kembalikan'),
        ),
      ],
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(demoRepositoryProvider).resetDemo();
      // Id percakapan lama sudah hilang di server: mulai percakapan baru dan
      // muat ulang data yang disimpan di memori.
      ref.read(chatControllerProvider.notifier).newConversation();
      ref
        ..invalidate(conversationsProvider)
        ..invalidate(alertsProvider)
        ..invalidate(mutedAlertsProvider)
        ..invalidate(pendingApprovalsProvider)
        ..invalidate(activityProvider)
        ..invalidate(listingDraftsProvider)
        ..invalidate(storeRulesProvider)
        ..invalidate(storesProvider)
        ..invalidate(dashboardProvider)
        ..invalidate(agentQuotaProvider);
      if (mounted) showIkToast(context, 'Data demo sudah kembali seperti semula');
    } catch (e) {
      if (mounted) showIkToast(context, e is ApiException ? e.message : 'Gagal mengembalikan data demo. Coba lagi.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.m),
      child: _Section(
        icon: FLucideIcons.flaskConical,
        title: 'Data demo',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Hapus hasil uji coba dan kembalikan toko, pesanan, serta percakapan demo seperti semula.',
              style: TextStyle(fontSize: 14, height: 1.45, color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s),
            IkButton(
              variant: IkButtonVariant.outline,
              onPressed: _busy ? null : _reset,
              icon: _busy ? null : FLucideIcons.rotateCcw,
              child: Text(_busy ? 'Mengembalikan data...' : 'Kembalikan data demo'),
            ),
          ],
        ),
      ),
    );
  }
}
