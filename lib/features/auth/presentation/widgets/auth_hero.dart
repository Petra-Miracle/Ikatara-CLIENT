import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Kepala layar Masuk/Daftar: logo di kotak timbul + judul + subjudul.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, required this.title, required this.subtitle, this.logoSize = 144});

  final String title;
  final String subtitle;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        AuthRaisedBox(
          radius: logoSize * 0.3,
          child: SizedBox.square(
            dimension: logoSize,
            child: Padding(
              padding: EdgeInsets.all(logoSize * 0.18),
              child: Image.asset('assets/Icons/Logo-Marks/logo-k.png', semanticLabel: 'Logo Ikatara'),
            ),
          ),
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
          child: Column(
            key: ValueKey(title),
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, height: 1.2, fontWeight: FontWeight.w700, color: c.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, letterSpacing: 1.6, color: c.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Permukaan timbul (kotak logo, tombol tema, tombol Google).
class AuthRaisedBox extends StatelessWidget {
  const AuthRaisedBox({super.key, required this.child, required this.radius});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette(context.ikatera);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: p.raisedGradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.rim, width: 1.5),
        boxShadow: p.raisedShadow,
      ),
      child: child,
    );
  }
}

/// Bentuk lengkung lembut di sudut layar. Hiasan saja, digambar dengan kode.
class AuthBackdropPainter extends CustomPainter {
  AuthBackdropPainter(this.colors);

  final IkateraColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final p = AuthPalette(colors);
    final w = size.width;

    void disc(Offset center, double r, Gradient gradient) {
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawCircle(center, r, Paint()..shader = gradient.createShader(rect));
    }

    // Lengkungan = cakram biru, lalu cakram lembut sedikit bergeser di atasnya.
    void arc(Offset center, double r, Offset shift, Gradient gradient) {
      disc(center, r, gradient);
      canvas.drawCircle(center + shift, r * 0.9, Paint()..color = p.raised);
      disc(center + shift, r * 0.9, p.raisedGradient);
    }

    arc(Offset(-w * 0.04, w * 0.16), w * 0.34, Offset(-w * 0.02, -w * 0.03), p.arc);
    disc(Offset(w * 1.0, w * 0.52), w * 0.12, p.orb);
    // Lengkungan bawah lebih pucat: teks bisa menyentuhnya saat huruf diperbesar.
    arc(Offset(-w * 0.06, size.height), w * 0.20, Offset(-w * 0.02, w * 0.03), p.orb);
    arc(Offset(w * 1.05, size.height + w * 0.02), w * 0.24, Offset(w * 0.02, w * 0.03), p.orb);
  }

  @override
  bool shouldRepaint(AuthBackdropPainter old) => old.colors != colors;
}
