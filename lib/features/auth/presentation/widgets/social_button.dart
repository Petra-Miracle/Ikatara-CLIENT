import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import 'auth_hero.dart';

/// Tombol kotak timbul (Google) dengan nama di bawahnya.
class SocialButton extends StatelessWidget {
  const SocialButton({super.key, required this.label, required this.symbol, required this.onPressed, this.busy = false});

  final String label;

  /// Ikon atau huruf di dalam kotak.
  final Widget symbol;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.l),
          onTap: busy ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AuthRaisedBox(
                  radius: AppRadius.l,
                  child: SizedBox.square(dimension: 60, child: Center(child: busy ? const FCircularProgress(semanticsLabel: 'Memproses') : symbol)),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol utama berbentuk pil: gradasi biru → violet, dengan status memuat.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final palette = AuthPalette(c);
    final radius = BorderRadius.circular(AppRadius.pill);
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
              constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 58),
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

/// Pemisah "ATAU LANJUT DENGAN".
class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'ATAU LANJUT DENGAN'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final line = Expanded(child: Divider(color: c.textSecondary.withValues(alpha: 0.35)));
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
                style: TextStyle(fontSize: 14, letterSpacing: 1.6, fontWeight: FontWeight.w500, color: c.textSecondary),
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
