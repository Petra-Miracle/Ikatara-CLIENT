import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Penyedia masuk dengan akun lain. Logo resmi dipakai sesuai panduan merek
/// masing-masing (lihat ASSETS_CREDITS.md); selain logo, semua warna dari token.
enum SocialProvider {
  google('Google', 'assets/Icons/Brands/google.svg'),
  facebook('Facebook', 'assets/Icons/Brands/facebook.svg');

  const SocialProvider(this.label, this.logo);

  final String label;
  final String logo;
}

/// Tombol bergaris "[logo] Google" / "[logo] Facebook".
class SocialButton extends StatelessWidget {
  const SocialButton({super.key, required this.provider, required this.onPressed, this.busy = false});

  final SocialProvider provider;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final radius = BorderRadius.circular(AppRadius.m);
    return Semantics(
      button: true,
      enabled: !busy && onPressed != null,
      label: 'Masuk dengan ${provider.label}',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: c.border, width: 1.2)),
        child: InkWell(
          borderRadius: radius,
          onTap: busy ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(
                    dimension: 22,
                    child: busy
                        ? const FCircularProgress(semanticsLabel: 'Memproses')
                        : SvgPicture.asset(provider.logo, width: 22, height: 22),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      provider.label,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol utama: gradasi biru → violet, dengan status memuat.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final palette = AuthPalette(c);
    final radius = BorderRadius.circular(AppRadius.m);
    return Semantics(
      button: true,
      enabled: !busy && onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: palette.button, borderRadius: radius, boxShadow: palette.buttonShadow),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: busy ? null : onPressed,
            // Tinggi minimum (bukan tetap), supaya label tidak terpotong saat teks diperbesar.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 56),
              child: Center(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  child: busy
                      ? SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: c.onPrimary,
                            semanticsLabel: 'Memproses',
                          ),
                        )
                      : Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.onPrimary),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pemisah "atau masuk dengan".
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final line = Expanded(child: Divider(color: c.border));
    // Label mendapat ruang dulu (satu baris), garis mengisi sisanya. Saat teks
    // diperbesar label turun baris, tidak meluap.
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          line,
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
            ),
          ),
          line,
        ],
      ),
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
    final c = context.ikatara;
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
