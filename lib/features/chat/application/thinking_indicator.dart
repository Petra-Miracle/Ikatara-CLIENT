// Ikatara — animasi loading respons agen AI.
// Taruh di: D:\Ikatara-CLIENT\lib\features\chat\presentation\widgets\ikatara_thinking_indicator.dart
//
// Tiga fase, sama dengan artboard "Animasi loading chat" di kanvas desain:
//   1. Berpikir      : percikan di avatar berputar + membesar, teks status berkilau, tiga titik.
//   2. Menjalankan tool : langkah agen muncul satu per satu (ikon berputar → centang).
//   3. Menyiapkan kartu : kerangka kartu berkilau (skeleton) di tempat kartu jawaban.
// Saat "kurangi gerakan" aktif di HP, semua animasi berhenti dan tampil statis.
//
// Contoh pemakaian (data langkah datang dari SSE event `agent.step` backend):
//
//   IkataraThinkingIndicator(
//     status: 'Menghitung omzet',
//     steps: const [
//       AgentStepView(label: 'Membaca pesanan Shopee', done: true),
//       AgentStepView(label: 'Menghitung omzet'),
//     ],
//     showSkeleton: false,
//   )
//
// Hanya memakai Flutter bawaan (tanpa paket tambahan).

import 'dart:math' as math;

import 'package:flutter/material.dart';

class IkataraColors {
  static const mengkuduLight = Color(0xFFE0644A);
  static const indigo = Color(0xFF1F2347);
  static const kunyit = Color(0xFFE3A93B);
  static const krem = Color(0xFFFAF7F2);
  static const surface = Color(0xFF171A23);
  static const surfaceBorder = Color(0xFF242835);
  static const shimmerBase = Color(0xFF1E2230);
  static const shimmerHighlight = Color(0xFF323849);
  static const textPrimary = Color(0xFFF2F0EC);
  static const textMuted = Color(0xFF8E93A8);
  static const success = Color(0xFF5FD3A7);
}

/// Satu langkah kerja agen yang ditampilkan saat loading.
class AgentStepView {
  const AgentStepView({required this.label, this.done = false});
  final String label;
  final bool done;
}

/// Gelembung loading lengkap: avatar + status + langkah + skeleton.
class IkataraThinkingIndicator extends StatelessWidget {
  const IkataraThinkingIndicator({
    super.key,
    required this.status,
    this.steps = const [],
    this.showSkeleton = false,
  });

  final String status;
  final List<AgentStepView> steps;
  final bool showSkeleton;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Ikatara sedang bekerja: $status',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IkataraAgentAvatar(animating: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 34,
                  child: Row(
                    children: [
                      Flexible(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _ShimmerText(status, key: ValueKey(status)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const _TypingDots(),
                    ],
                  ),
                ),
                if (steps.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _StepsCard(steps: steps),
                ],
                if (showSkeleton) ...[
                  const SizedBox(height: 12),
                  const _SkeletonCard(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar agen: monogram "ik" dengan percikan yang berputar saat [animating].
class IkataraAgentAvatar extends StatefulWidget {
  const IkataraAgentAvatar({super.key, this.animating = false, this.size = 34});
  final bool animating;
  final double size;

  @override
  State<IkataraAgentAvatar> createState() => _IkataraAgentAvatarState();
}

class _IkataraAgentAvatarState extends State<IkataraAgentAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant IkataraAgentAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.animating && !reduce) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final glow = widget.animating ? (0.35 + 0.55 * math.sin(math.pi * t)) : 0.0;
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            color: IkataraColors.indigo,
            shape: BoxShape.circle,
            boxShadow: [
              if (glow > 0)
                BoxShadow(
                  color: IkataraColors.kunyit.withValues(alpha: glow * 0.6),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(s * 0.12),
            child: CustomPaint(painter: _MonogramPainter(t: widget.animating ? t : 0)),
          ),
        );
      },
    );
  }
}

class _MonogramPainter extends CustomPainter {
  _MonogramPainter({required this.t});
  final double t; // 0..1 fase putaran percikan

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 120;
    canvas
      ..save()
      ..scale(k)
      ..translate(-5, 0);

    // Batang i (penjual)
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(31, 46, 18, 58), const Radius.circular(9)),
      Paint()..color = IkataraColors.mengkuduLight,
    );

    // Lengan k (agen AI)
    final arms = Path()
      ..moveTo(90, 46)
      ..lineTo(58, 75)
      ..lineTo(90, 104);
    canvas.drawPath(
      arms,
      Paint()
        ..color = IkataraColors.krem
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Percikan (titik i): berputar 90° dan membesar di tengah siklus
    const r = 15.0, a = 1.8, b = 3.6;
    final spark = Path()
      ..moveTo(0, -r)
      ..cubicTo(a, -b, b, -a, r, 0)
      ..cubicTo(b, a, a, b, 0, r)
      ..cubicTo(-a, b, -b, a, -r, 0)
      ..cubicTo(-b, -a, -a, -b, 0, -r)
      ..close();
    final eased = Curves.easeInOut.transform(t);
    canvas
      ..save()
      ..translate(40, 25)
      ..rotate(eased * math.pi / 2)
      ..scale(1 + 0.3 * math.sin(math.pi * t))
      ..drawPath(spark, Paint()..color = IkataraColors.kunyit)
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _MonogramPainter old) => old.t != t;
}

/// Pengendali animasi berulang yang otomatis berhenti saat "kurangi gerakan" aktif.
mixin _LoopingAnimation<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(vsync: this, duration: loopDuration);
  Duration get loopDuration;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      loop.stop();
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

class _ShimmerText extends StatefulWidget {
  const _ShimmerText(this.text, {super.key});
  final String text;

  @override
  State<_ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<_ShimmerText>
    with SingleTickerProviderStateMixin, _LoopingAnimation<_ShimmerText> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 2000);

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white);
    final text = Text(widget.text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(widget.text, style: style.copyWith(color: const Color(0xFFC9CCE3)));
    }
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) {
        final x = -3 + 4 * (1 - loop.value);
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x, 0),
            end: Alignment(x + 2, 0),
            colors: const [IkataraColors.textMuted, IkataraColors.krem, IkataraColors.textMuted],
          ).createShader(rect),
          child: child,
        );
      },
      child: text,
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin, _LoopingAnimation<_TypingDots> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1200);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: loop,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (loop.value - i * 0.125) % 1.0;
            final up = phase < 0.4 ? math.sin(phase / 0.4 * math.pi) : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Transform.translate(
                offset: Offset(0, -3 * up),
                child: Opacity(
                  opacity: 0.25 + 0.75 * up,
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(color: IkataraColors.kunyit, shape: BoxShape.circle),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.steps});
  final List<AgentStepView> steps;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: IkataraColors.surface,
          border: Border.all(color: IkataraColors.surfaceBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: s.done
                          ? const DecoratedBox(
                              decoration: BoxDecoration(color: Color(0xFF1D3B33), shape: BoxShape.circle),
                              child: Icon(Icons.check_rounded, size: 12, color: IkataraColors.success),
                            )
                          : const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: IkataraColors.kunyit,
                              backgroundColor: Color(0xFF343A4C),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.label,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: s.done ? IkataraColors.textMuted : IkataraColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard();

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin, _LoopingAnimation<_SkeletonCard> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1400);

  Widget _bar(double widthFactor, double height) => FractionallySizedBox(
        widthFactor: widthFactor,
        child: _ShimmerBox(animation: loop, height: height),
      );

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: IkataraColors.surface,
          border: Border.all(color: IkataraColors.surfaceBorder),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _bar(0.4, 10),
            const SizedBox(height: 12),
            _bar(0.7, 22),
            const SizedBox(height: 12),
            SizedBox(
              height: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final f in const [0.45, 0.7, 1.0]) ...[
                    Expanded(child: _ShimmerBox(animation: loop, height: 56 * f)),
                    if (f != 1.0) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({required this.animation, required this.height});
  final Animation<double> animation;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final x = -3 + 4 * (1 - animation.value);
        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(
              begin: Alignment(x, 0),
              end: Alignment(x + 2, 0),
              colors: const [IkataraColors.shimmerBase, IkataraColors.shimmerHighlight, IkataraColors.shimmerBase],
            ),
          ),
        );
      },
    );
  }
}
