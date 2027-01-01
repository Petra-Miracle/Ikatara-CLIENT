import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Monogram "ik" Ikatara (assets/Icons/New/Ikatara-Monogram-ik.zip):
/// batang i (mengkudu, penjual) + lengan k (agen AI) + percikan kunyit.
///
/// Digambar dengan kode (geometri sama persis dengan SVG di
/// `assets/Icons/Logo-Marks/`) supaya percikannya bisa dianimasikan.
/// Di bawah 48 px memakai versi "kecil" (titik belah ketupat, garis lebih
/// tebal), sesuai aturan pakai logo.
class IkataraMonogram extends StatelessWidget {
  const IkataraMonogram({super.key, this.size = 48, this.onDark = false, this.sparkPhase = 0, this.small});

  final double size;

  /// true: warna untuk latar gelap/indigo (batang mengkudu terang, lengan krem).
  final bool onDark;

  /// 0..1: fase putaran percikan (animasi "berpikir"). 0 = diam.
  final double sparkPhase;

  /// Paksa versi kecil/besar. null = otomatis (kecil bila di bawah 48 px).
  final bool? small;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: MonogramPainter(onDark: onDark, small: small ?? size < 48, phase: sparkPhase),
      );
}

class MonogramPainter extends CustomPainter {
  const MonogramPainter({required this.onDark, required this.small, this.phase = 0});

  final bool onDark;
  final bool small;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final stem = onDark ? IkataraBrand.mengkuduLight : IkataraBrand.mengkudu;
    final arm = onDark ? IkataraBrand.krem : IkataraBrand.indigo;
    final w = small ? 20.0 : 18.0;
    canvas
      ..save()
      ..scale(size.width / 120)
      ..translate(-5, 0)
      // Batang i.
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(31, 46, w, 58), Radius.circular(w / 2)), Paint()..color = stem)
      // Lengan k.
      ..drawPath(
        Path()
          ..moveTo(90, 46)
          ..lineTo(small ? 60 : 58, 75)
          ..lineTo(90, 104),
        Paint()
          ..color = arm
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    final spark = Paint()..color = IkataraBrand.kunyit;
    if (small) {
      // Titik belah ketupat untuk ukuran kecil.
      canvas
        ..save()
        ..translate(41, 25)
        ..rotate(math.pi / 4)
        ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -11, 22, 22), const Radius.circular(4)), spark)
        ..restore();
    } else {
      // Percikan: berputar 90° dan membesar di tengah siklus saat [phase] > 0.
      final path = Path()
        ..moveTo(0, -15)
        ..cubicTo(1.8, -3.6, 3.6, -1.8, 15, 0)
        ..cubicTo(3.6, 1.8, 1.8, 3.6, 0, 15)
        ..cubicTo(-1.8, 3.6, -3.6, 1.8, -15, 0)
        ..cubicTo(-3.6, -1.8, -1.8, -3.6, 0, -15)
        ..close();
      canvas
        ..save()
        ..translate(40, 25)
        ..rotate(Curves.easeInOut.transform(phase) * math.pi / 2)
        ..scale(1 + 0.3 * math.sin(math.pi * phase))
        ..drawPath(path, spark)
        ..restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(MonogramPainter old) => old.onDark != onDark || old.small != small || old.phase != phase;
}

/// Ikon agen: monogram di lingkaran indigo. Saat [working], percikan berputar
/// dan lingkaran berpendar kunyit. Berhenti bila "kurangi animasi" aktif.
class AgentAvatar extends StatefulWidget {
  const AgentAvatar({super.key, this.size = 24, this.working = false});

  final double size;
  final bool working;

  @override
  State<AgentAvatar> createState() => _AgentAvatarState();
}

class _AgentAvatarState extends State<AgentAvatar> with SingleTickerProviderStateMixin {
  // Hanya dibuat bila perlu bergerak (hemat ticker untuk ikon statis).
  AnimationController? _spin;

  AnimationController _ensureSpin() =>
      _spin ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  bool get _shouldSpin => widget.working && !MediaQuery.disableAnimationsOf(context);

  void _syncSpin() {
    if (_shouldSpin && !(_spin?.isAnimating ?? false)) _ensureSpin().repeat();
    if (!_shouldSpin) _spin?.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncSpin();
  }

  @override
  void didUpdateWidget(AgentAvatar old) {
    super.didUpdateWidget(old);
    _syncSpin();
  }

  @override
  void dispose() {
    _spin?.dispose();
    super.dispose();
  }

  Widget _face(double t) {
    final s = widget.size;
    final glow = _shouldSpin ? 0.35 + 0.55 * math.sin(math.pi * t) : 0.0;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        color: IkataraBrand.indigo,
        shape: BoxShape.circle,
        boxShadow: [
          if (glow > 0)
            BoxShadow(color: IkataraBrand.kunyit.withValues(alpha: glow * 0.6), blurRadius: s * 0.4, spreadRadius: 1),
        ],
      ),
      padding: EdgeInsets.all(s * 0.12),
      // Saat bergerak selalu versi percikan (yang berputar), supaya bentuknya tidak berganti.
      child: IkataraMonogram(size: s * 0.76, onDark: true, sparkPhase: t, small: !_shouldSpin && s * 0.76 < 48),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.working ? 'Ikatara sedang bekerja' : 'Ikatara',
      excludeSemantics: true,
      child: _shouldSpin
          ? AnimatedBuilder(animation: _ensureSpin(), builder: (_, _) => _face(_spin!.value))
          : _face(0),
    );
  }
}

/// Teks bergradasi brand (hanya untuk sapaan, AGENTS.md §11.2 butir 1).
class GradientText extends StatelessWidget {
  const GradientText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) =>
          BrandGradient.forText(Theme.of(context).brightness).createShader(Offset.zero & bounds.size),
      child: Text(text, style: style),
    );
  }
}
