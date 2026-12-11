import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme.dart';

/// Tombol outline setengah lebar (Google / Akun Demo).
class SocialButton extends StatelessWidget {
  const SocialButton({super.key, required this.label, required this.icon, required this.onPressed, this.busy = false});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.m)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: busy
            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.textPrimary))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: c.textPrimary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Tombol utama lebar penuh (tinggi 54, radius 16) dengan status memuat.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.primary.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.m)),
        ),
        child: busy
            ? Semantics(
                label: 'Memproses',
                child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: c.onPrimary)),
              )
            : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Pemisah "ATAU LANJUT DENGAN".
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'ATAU LANJUT DENGAN'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Row(
      children: [
        Expanded(child: Divider(color: c.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: TextStyle(fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: c.textSecondary)),
        ),
        Expanded(child: Divider(color: c.border)),
      ],
    );
  }
}

/// Error dari server: banner kecil di atas tombol utama (bukan dialog).
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.tint(c.riskHigh),
          borderRadius: BorderRadius.circular(AppRadius.s),
          border: Border.all(color: c.riskHigh.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? LucideIcons.circleAlert, size: 20, color: c.riskHigh),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: TextStyle(fontSize: 14, color: c.textPrimary))),
          ],
        ),
      ),
    );
  }
}
