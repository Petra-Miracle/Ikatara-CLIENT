import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/health.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../auth/application/session_controller.dart';
import '../../chat/application/alerts_controller.dart';
import '../../chat/data/chat_models.dart';

/// Pengaturan: akun, tema, jenis peringatan, status server.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final health = ref.watch(serverHealthProvider);
    final user = ref.watch(currentUserProvider);
    final (String status, Color statusColor, IconData statusIcon) = switch (health) {
      AsyncData(value: true) => ('Tersambung', c.positive, FLucideIcons.circleCheckBig),
      AsyncData() || AsyncError() => ('Tidak tersambung', c.negative, FLucideIcons.wifiOff),
      _ => ('Memeriksa...', c.textSecondary, FLucideIcons.refreshCw),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (user != null) ...[
            IkGroup(
              children: [
                IkRow(
                  leading: FAvatar.raw(
                    style: .delta(backgroundColor: c.userBubble),
                    child: Text(user.initials, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
                  ),
                  title: user.name,
                  subtitle: Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
          const IkSectionHeader('Tampilan'),
          IkSegmented<ThemeMode>(
            options: const [(ThemeMode.system, 'Ikuti HP'), (ThemeMode.light, 'Terang'), (ThemeMode.dark, 'Gelap')],
            selected: ref.watch(themeModeProvider),
            onSelect: (mode) => ref.read(themeModeProvider.notifier).set(mode),
          ),
          const SizedBox(height: 24),
          const _AlertSettings(),
          IkGroup(
            children: [
              IkRow(
                leading: Icon(statusIcon, size: 20, color: statusColor),
                title: 'Server',
                // Di bawah judul, bukan di kanan, supaya tetap muat saat teks diperbesar.
                subtitle: Text(status, style: TextStyle(fontWeight: FontWeight.w600, color: statusColor)),
                onTap: () => ref.invalidate(serverHealthProvider),
              ),
              IkRow(
                leading: Icon(FLucideIcons.logOut, size: 20, color: c.negative),
                title: 'Keluar',
                onTap: () => ref.read(sessionProvider.notifier).logout(),
              ),
            ],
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
    final c = context.ikatera;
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
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IkSectionHeader('Peringatan'),
          IkGroup(
            children: [
              for (final (kind, icon, label) in _rows)
                IkRow(
                  leading: Icon(icon, size: 20, color: c.textSecondary),
                  title: label,
                  onTap: () => set(kind, muted.contains(kind)),
                  trailing: Semantics(
                    label: label,
                    child: SizedBox(
                      width: IkButton.minHeight + 4,
                      height: IkButton.minHeight,
                      child: Center(child: FSwitch(value: !muted.contains(kind), onChange: (v) => set(kind, v))),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
