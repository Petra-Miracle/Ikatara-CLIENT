// Animasi loading saat agen berpikir, dari desain tim
// (artboard "Animasi loading chat"). Tiga fase:
//   1. Berpikir          : percikan di avatar berputar + berpendar, teks status berkilau, tiga titik.
//   2. Menjalankan tool  : langkah agen muncul satu per satu (ikon berputar → centang).
//   3. Menyiapkan kartu  : kerangka berkilau (skeleton) sesuai bentuk jawaban yang
//                          diperkirakan ([ThinkingPreview]): teks, daftar, atau grafik.
//                          Sapaan singkat tidak memunculkan kerangka.
// Saat "kurangi animasi" aktif di HP, semua animasi berhenti dan tampil statis.
// Warna lewat token tema (AGENTS.md §11.2), kecuali warna monogram dan titik
// (kunyit, warna logo).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../application/thinking_preview.dart';

/// Satu langkah kerja agen yang ditampilkan saat loading.
class ThinkingStep {
  const ThinkingStep({required this.label, this.done = false});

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
    this.preview = ThinkingPreview.text,
  });

  final String status;
  final List<ThinkingStep> steps;
  final bool showSkeleton;

  /// Bentuk kerangka; [ThinkingPreview.none] = tanpa kerangka sama sekali.
  final ThinkingPreview preview;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: status,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AgentAvatar(size: 34, working: true),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 34),
                  child: Row(
                    children: [
                      Flexible(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: ExcludeSemantics(child: _ShimmerText(status, key: ValueKey(status))),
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
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  alignment: Alignment.topCenter,
                  child: showSkeleton && preview != ThinkingPreview.none
                      ? Padding(padding: const EdgeInsets.only(top: AppSpacing.s), child: _Skeleton(preview: preview))
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Animasi berulang yang otomatis berhenti saat "kurangi animasi" aktif.
mixin _LoopingAnimation<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(vsync: this, duration: loopDuration);

  Duration get loopDuration;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion) {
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

/// Teks status dengan kilau yang bergerak.
class _ShimmerText extends StatefulWidget {
  const _ShimmerText(this.text, {super.key});

  final String text;

  @override
  State<_ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<_ShimmerText> with SingleTickerProviderStateMixin, _LoopingAnimation<_ShimmerText> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 2000);

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final style = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textSecondary, height: 1.35);
    final text = Text(widget.text, style: style);
    if (reduceMotion) return text;
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) {
        final x = -3 + 4 * (1 - loop.value);
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x, 0),
            end: Alignment(x + 2, 0),
            // Kedua ujung lolos kontras AA di atas latar (textSecondary & textPrimary).
            colors: [c.textSecondary, c.textPrimary, c.textSecondary],
          ).createShader(rect),
          child: child,
        );
      },
      child: text,
    );
  }
}

/// Tiga titik yang melompat bergantian.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin, _LoopingAnimation<_TypingDots> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1200);

  @override
  Widget build(BuildContext context) {
    Widget dot(double up) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Transform.translate(
            offset: Offset(0, -3 * up),
            child: Opacity(
              opacity: 0.35 + 0.65 * up,
              child: const SizedBox.square(
                dimension: 6,
                child: DecoratedBox(decoration: BoxDecoration(color: IkataraBrand.kunyit, shape: BoxShape.circle)),
              ),
            ),
          ),
        );
    return ExcludeSemantics(
      child: reduceMotion
          ? Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < 3; i++) dot(0.6)])
          : AnimatedBuilder(
              animation: loop,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final phase = (loop.value - i * 0.125) % 1.0;
                  return dot(phase < 0.4 ? math.sin(phase / 0.4 * math.pi) : 0.0);
                }),
              ),
            ),
    );
  }
}

/// Daftar langkah agen: berputar saat berjalan, centang saat selesai.
class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.steps});

  final List<ThinkingStep> steps;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(AppRadius.m),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 18,
                      child: s.done
                          ? DecoratedBox(
                              decoration: BoxDecoration(color: c.tint(c.riskLow), shape: BoxShape.circle),
                              child: Icon(FLucideIcons.check, size: 12, color: c.riskLow),
                            )
                          : MediaQuery.disableAnimationsOf(context)
                              ? Icon(FLucideIcons.loader, size: 16, color: c.primary)
                              : CircularProgressIndicator(strokeWidth: 2, color: c.primary, backgroundColor: c.border),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.label,
                        style: TextStyle(fontSize: 14, height: 1.4, color: s.done ? c.textSecondary : c.textPrimary),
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

/// Kerangka jawaban yang berkilau, bentuknya mengikuti [preview].
class _Skeleton extends StatefulWidget {
  const _Skeleton({required this.preview});

  final ThinkingPreview preview;

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton> with SingleTickerProviderStateMixin, _LoopingAnimation<_Skeleton> {
  @override
  Duration get loopDuration => const Duration(milliseconds: 1400);

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    Widget bar(double widthFactor, double height) =>
        FractionallySizedBox(widthFactor: widthFactor, child: _ShimmerBox(animation: loop, height: height));
    Widget card(Widget child) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.m),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(AppRadius.l),
          ),
          child: child,
        );

    final Widget body = switch (widget.preview) {
      // Seperti agen sedang mengetik paragraf: baris teks tanpa kartu.
      ThinkingPreview.text || ThinkingPreview.none => Column(
          key: const ValueKey('skeleton-text'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(0.92, 12),
            const SizedBox(height: 10),
            bar(0.84, 12),
            const SizedBox(height: 10),
            bar(0.55, 12),
          ],
        ),
      // Daftar kartu: ikon bulat + dua baris per item.
      ThinkingPreview.list => card(Column(
          key: const ValueKey('skeleton-list'),
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.m),
              Row(
                children: [
                  SizedBox.square(
                    dimension: 32,
                    child: ClipOval(child: _ShimmerBox(animation: loop, height: 32)),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [bar(i == 1 ? 0.6 : 0.75, 12), const SizedBox(height: 8), bar(0.4, 10)],
                    ),
                  ),
                ],
              ),
            ],
          ],
        )),
      // Ringkasan angka + grafik batang.
      ThinkingPreview.chart => card(Column(
          key: const ValueKey('skeleton-chart'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bar(0.4, 10),
            const SizedBox(height: AppSpacing.s),
            bar(0.7, 22),
            const SizedBox(height: AppSpacing.s),
            SizedBox(
              height: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final f in const [0.45, 0.7, 1.0]) ...[
                    Expanded(child: _ShimmerBox(animation: loop, height: 56 * f)),
                    if (f != 1.0) const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
          ],
        )),
    };
    return ExcludeSemantics(child: body);
  }
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({required this.animation, required this.height});

  final Animation<double> animation;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final base = c.surfaceMuted;
    final highlight = c.isDark ? c.border : c.bg;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final x = -3 + 4 * (1 - animation.value);
        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            gradient: LinearGradient(begin: Alignment(x, 0), end: Alignment(x + 2, 0), colors: [base, highlight, base]),
          ),
        );
      },
    );
  }
}
