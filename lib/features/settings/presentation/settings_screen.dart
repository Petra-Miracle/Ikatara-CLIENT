import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import '../../../core/network/health.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../auth/application/session_controller.dart';

/// Pengaturan: akun, tema, status server.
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
          IkGroup(
            children: [
              IkRow(
                leading: Icon(statusIcon, size: 20, color: statusColor),
                title: 'Server',
                trailing: Text(status, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: statusColor)),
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
