import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Ikon agen: belah ketupat bergradasi brand (motif garis tenun sederhana).
/// Berputar pelan saat [working] = true. Sengaja bukan bentuk sparkle
/// (AGENTS.md §11.2 butir 7).
class AgentAvatar extends StatefulWidget {
  const AgentAvatar({super.key, this.size = 24, this.working = false});

  final double size;
  final bool working;

  @override
  State<AgentAvatar> createState() => _AgentAvatarState();
}

class _AgentAvatarState extends State<AgentAvatar> with SingleTickerProviderStateMixin {
  // Hanya dibuat bila perlu berputar (hemat ticker untuk ikon statis).
  AnimationController? _spin;

  AnimationController _ensureSpin() =>
      _spin ??= AnimationController(vsync: this, duration: const Duration(seconds: 2));

  /// Putar hanya bila agen sedang bekerja DAN pengguna tidak meminta
  /// pengurangan animasi (aksesibilitas, prefers-reduced-motion).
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

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(size: Size.square(widget.size), painter: _DiamondPainter(context.ikatera.surface));
    return Semantics(
      label: widget.working ? 'Ikatera sedang bekerja' : 'Ikatera',
      excludeSemantics: true,
      child: _shouldSpin ? RotationTransition(turns: _ensureSpin(), child: mark) : mark,
    );
  }
}

class _DiamondPainter extends CustomPainter {
  _DiamondPainter(this.inner);

  final Color inner;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    Path diamond(double r) => Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..close();

    final rect = Offset.zero & size;
    canvas.drawPath(diamond(s / 2), Paint()..shader = BrandGradient.linear.createShader(rect));
    // Belah ketupat dalam: garis tenun.
    canvas.drawPath(diamond(s * 0.22), Paint()..color = inner);
    canvas.drawPath(
      diamond(s * 0.36),
      Paint()
        ..color = inner
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, s * 0.06),
    );
  }

  @override
  bool shouldRepaint(_DiamondPainter old) => old.inner != inner;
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
