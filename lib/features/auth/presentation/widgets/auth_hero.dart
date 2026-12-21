import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';

/// Hero gelap layar Masuk/Daftar: gradasi gelap + garis tenun bercahaya
/// (CustomPainter, bukan gambar) + logo + judul yang berganti per tab.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, required this.title, required this.subtitle, this.compact = false});

  final String title;
  final String subtitle;

  /// Saat keyboard muncul: hanya logo (ruang hero tinggal ±80dp); tab
  /// Masuk/Daftar di kartu sudah menunjukkan posisi.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AuthHeroColors.background),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(child: WeaveGlow(animate: !reduceMotion)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, compact ? 8 : 12, 24, compact ? AppRadius.xl + 4 : 40),
              // Tinggi hero tetap: bila teks diperbesar, isi mengecil secukupnya
              // (bukan meluap). Pada teks 1,5× pengecilannya ±15%.
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: _contentWidth(context),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const IkateraWordmark(),
                        if (!compact) ...[
                          const SizedBox(height: 16),
                          AnimatedSwitcher(
                            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
                            transitionBuilder: (child, animation) => FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween(begin: const Offset(0, 0.15), end: Offset.zero)
                                    .chain(CurveTween(curve: Curves.easeOutCubic))
                                    .animate(animation),
                                child: child,
                              ),
                            ),
                            child: Column(
                              key: ValueKey(title),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.displayFontFamily,
                                    fontStyle: FontStyle.italic,
                                    fontVariations: [FontVariation('wght', 700)],
                                    fontWeight: FontWeight.w700,
                                    fontSize: 32,
                                    height: 1.15,
                                    color: AuthHeroColors.text,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(fontSize: 15, color: AuthHeroColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lebar isi hero = lebar layar dikurangi padding samping, supaya judul tetap
/// turun baris normal di dalam [FittedBox].
double _contentWidth(BuildContext context) => MediaQuery.sizeOf(context).width - 48;

/// Logo agen + "Ikatera": "Ika" putih, "tera" bergradasi brand (gradasi hanya
/// untuk logo, AGENTS.md §11.2 butir 1).
class IkateraWordmark extends StatelessWidget {
  const IkateraWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, letterSpacing: 0.2);
    return Semantics(
      label: 'Ikatera',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AgentAvatar(size: 32),
          const SizedBox(width: 10),
          Text('Ika', style: style.copyWith(color: AuthHeroColors.text)),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => BrandGradient.forText(Brightness.dark).createShader(bounds),
            child: Text('tera', style: style.copyWith(color: AuthHeroColors.text)),
          ),
        ],
      ),
    );
  }
}

/// Garis zigzag/belah ketupat ala motif tenun yang berdenyut pelan (3,5 dtk).
/// Mati bila "kurangi gerakan" aktif. Satu painter, tanpa rebuild widget.
class WeaveGlow extends StatefulWidget {
  const WeaveGlow({super.key, this.animate = true});

  final bool animate;

  @override
  State<WeaveGlow> createState() => _WeaveGlowState();
}

class _WeaveGlowState extends State<WeaveGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 3500), value: 0.5);

  @override
  void initState() {
    super.initState();
    if (widget.animate) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(WeaveGlow old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.animate && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0.5;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: WeavePainter(_pulse)));
}

class WeavePainter extends CustomPainter {
  WeavePainter(this.pulse) : super(repaint: pulse);

  final Animation<double> pulse;

  /// Satu garis zigzag diagonal dari kiri atas ke tengah, dengan belah ketupat
  /// kecil di setiap puncak (motif ikat).
  Path _weave(Size size, double offsetX, double amplitude) {
    final path = Path();
    final start = Offset(-size.width * 0.1 + offsetX, -size.height * 0.05);
    final end = Offset(size.width * 0.75 + offsetX, size.height * 0.75);
    const steps = 9;
    final dx = (end.dx - start.dx) / steps;
    final dy = (end.dy - start.dy) / steps;
    path.moveTo(start.dx, start.dy);
    for (var i = 1; i <= steps; i++) {
      final side = i.isOdd ? amplitude : -amplitude;
      final p = Offset(start.dx + dx * i + side * 0.7, start.dy + dy * i - side * 0.7);
      path.lineTo(p.dx, p.dy);
      if (i.isOdd) {
        final d = amplitude * 0.35;
        path
          ..addPolygon([p.translate(0, -d), p.translate(d, 0), p.translate(0, d), p.translate(-d, 0)], true)
          ..moveTo(p.dx, p.dy);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOut.transform(pulse.value);
    final opacity = 0.4 + 0.3 * t; // 40–70%
    final amplitude = size.shortestSide * 0.06;
    for (final (offset, scale) in [(0.0, 1.0), (size.width * 0.22, 0.7)]) {
      final path = _weave(size, offset, amplitude * scale);
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * scale
        ..color = AuthHeroColors.weave.withValues(alpha: opacity * 0.35 * scale)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * scale
        ..strokeJoin = StrokeJoin.round
        ..color = AuthHeroColors.weave.withValues(alpha: opacity * scale);
      canvas
        ..drawPath(path, glow)
        ..drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(WeavePainter old) => old.pulse != pulse;
}
