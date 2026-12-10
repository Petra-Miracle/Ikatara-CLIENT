import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';

/// Tampilan kosong (mis. antrean persetujuan kosong).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = LucideIcons.circleCheckBig,
    this.action,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return _StateLayout(
      iconBg: c.tint(c.riskLow),
      iconFg: c.riskLow,
      icon: icon,
      title: title,
      subtitle: subtitle,
      actions: [?action],
    );
  }
}

/// Tampilan error yang ramah + tombol "Coba lagi".
/// Default-nya pesan saat agen/server tidak bisa dihubungi; draf tetap aman.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.title = 'Agen sedang tidak bisa dihubungi',
    this.subtitle = 'Draf yang sudah dibuat tetap tersimpan.',
    required this.onRetry,
    this.secondaryAction,
  });

  final String title;
  final String subtitle;
  final VoidCallback onRetry;

  /// Mis. tombol "Simpan draf dulu".
  final Widget? secondaryAction;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return _StateLayout(
      iconBg: c.tint(c.riskHigh),
      iconFg: c.riskHigh,
      icon: LucideIcons.wifiOff,
      title: title,
      subtitle: subtitle,
      actions: [
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(LucideIcons.refreshCw, size: 18),
          label: const Text('Coba lagi'),
        ),
        ?secondaryAction,
      ],
    );
  }
}

class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.iconBg,
    required this.iconFg,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actions,
  });

  final Color iconBg;
  final Color iconFg;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.ikatera;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: iconFg),
            ),
          ),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: colors.textSecondary)),
          for (final a in actions) ...[const SizedBox(height: 10), a],
        ],
      ),
    );
  }
}
