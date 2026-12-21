import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Tombol outline setengah lebar (Google / Akun Demo), berbasis [FButton].
class SocialButton extends StatelessWidget {
  const SocialButton({super.key, required this.label, required this.icon, required this.onPressed, this.busy = false});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    // Tinggi minimum (bukan tetap): saat teks diperbesar tombol boleh
    // memanjang dan label turun baris, tidak terpotong "…".
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: FButton(
        variant: .outline,
        onPress: busy ? null : onPressed,
        prefix: busy ? const FCircularProgress(size: .sm, semanticsLabel: 'Memproses') : Icon(icon, size: 20),
        // Selalu di dalam Expanded (lebar terbatas), jadi Flexible aman.
        child: Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Tombol utama lebar penuh (tinggi minimal 54, radius 16) dengan status memuat, berbasis [FButton].
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    // Tinggi minimum (bukan tetap), supaya label tidak terpotong saat teks diperbesar.
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 54),
      child: FButton(
        onPress: busy ? null : onPressed,
        child: busy
            ? const FCircularProgress(semanticsLabel: 'Memproses')
            : Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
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
        // Flexible: saat teks diperbesar label turun baris (garis memendek),
        // tidak meluap ke kanan.
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: c.textSecondary),
            ),
          ),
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
            Icon(icon ?? FLucideIcons.circleAlert, size: 20, color: c.riskHigh),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message, style: TextStyle(fontSize: 14, color: c.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}
