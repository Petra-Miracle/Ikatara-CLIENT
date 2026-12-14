import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../ik_ui.dart';

/// Ukuran teks minimum di grafik (AGENTS.md §11.1: ≥14sp, termasuk label grafik).
const double chartFontSize = 14;

/// Gaya bersama grafik Ikatera: grid samar, tanpa bingkai, teks memakai token teks.
class IkChartStyle {
  const IkChartStyle._();

  static TextStyle axis(IkateraColors c) => TextStyle(fontSize: chartFontSize, color: c.textSecondary);

  static TextStyle label(IkateraColors c, {FontWeight weight = FontWeight.w600}) =>
      TextStyle(fontSize: chartFontSize, fontWeight: weight, color: c.textPrimary);

  static FlGridData grid(IkateraColors c, {double? interval}) => FlGridData(
    drawVerticalLine: false,
    horizontalInterval: interval,
    getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
  );

  static FlBorderData border(IkateraColors c) =>
      FlBorderData(show: true, border: Border(bottom: BorderSide(color: c.border)));

  static const tooltipPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 6);

  static BorderRadius get tooltipRadius => BorderRadius.circular(AppRadius.s);

  static BorderSide tooltipBorder(IkateraColors c) => BorderSide(color: c.border);

  /// Jarak garis bantu sumbu-y yang "bulat" (1/2/2,5/5 × 10ⁿ) supaya ±[ticks] label.
  /// Hanya untuk tampilan sumbu, bukan perhitungan data.
  static double niceInterval(num max, {int ticks = 4}) {
    if (max <= 0) return 1;
    final raw = max / ticks;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final n = raw / mag;
    final nice = n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10;
    return nice * mag;
  }

  /// Label sumbu-y satu baris (tidak terpotong).
  static Widget axisText(String text, IkateraColors c) =>
      Text(text, maxLines: 1, softWrap: false, overflow: TextOverflow.visible, style: axis(c));

  /// Langkah label sumbu-x supaya label 14sp tidak bertumpuk.
  static int labelStep(int count, double width, {double slot = 48}) {
    if (count <= 1 || width <= 0) return 1;
    final fit = (width / slot).floor().clamp(1, count);
    return (count / fit).ceil();
  }
}

/// Bingkai semua grafik: status memuat / gagal / kosong, label aksesibilitas,
/// dan [RepaintBoundary] supaya grafik tidak ikut digambar ulang saat chat bergulir.
class IkChartFrame extends StatelessWidget {
  const IkChartFrame({
    super.key,
    required this.height,
    required this.semanticsLabel,
    required this.isEmpty,
    required this.builder,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyMessage = 'Belum ada data untuk periode ini.',
    this.header,
    this.footer,
  });

  final double height;

  /// Ringkasan isi grafik untuk pembaca layar (angka sudah diformat dari data backend).
  final String semanticsLabel;
  final bool isEmpty;
  final WidgetBuilder builder;
  final bool loading;

  /// Pesan gagal; non-null = tampilkan status gagal.
  final String? error;
  final VoidCallback? onRetry;
  final String emptyMessage;

  /// Mis. legenda (di atas grafik).
  final Widget? header;

  /// Mis. catatan dasar hitungan (di bawah grafik).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    if (loading) {
      return SizedBox(height: height, child: const Center(child: IkProgress(semanticsLabel: 'Memuat grafik')));
    }
    if (error != null) {
      return SizedBox(
        height: height,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(FLucideIcons.cloudAlert, color: c.textSecondary),
              const SizedBox(height: 8),
              Text(error!, textAlign: TextAlign.center, style: IkChartStyle.axis(c)),
              if (onRetry != null) ...[
                const SizedBox(height: 8),
                IkButton(
                  variant: IkButtonVariant.outline,
                  onPressed: onRetry,
                  icon: FLucideIcons.refreshCw,
                  child: const Text('Coba lagi'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(FLucideIcons.chartNoAxesColumn, color: c.textSecondary),
              const SizedBox(height: 8),
              Text(emptyMessage, textAlign: TextAlign.center, style: IkChartStyle.axis(c)),
            ],
          ),
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) ...[header!, const SizedBox(height: 16)],
        Semantics(
          container: true,
          label: semanticsLabel,
          child: ExcludeSemantics(
            child: RepaintBoundary(child: SizedBox(height: height, child: builder(context))),
          ),
        ),
        if (footer != null) ...[const SizedBox(height: 8), footer!],
      ],
    );
  }
}

/// Satu entri legenda: tanda warna + label teks (identitas tidak hanya lewat warna).
class IkLegendEntry {
  const IkLegendEntry({required this.label, required this.color, this.dashed = false});

  final String label;
  final Color color;

  /// Garis putus-putus (mis. perkiraan), bukan titik.
  final bool dashed;
}

class IkChartLegend extends StatelessWidget {
  const IkChartLegend({super.key, required this.entries});

  final List<IkLegendEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final e in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (e.dashed)
                SizedBox(width: 18, height: 10, child: CustomPaint(painter: _DashPainter(e.color)))
              else
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: e.color, shape: BoxShape.circle),
                ),
              const SizedBox(width: 6),
              Text(e.label, style: IkChartStyle.label(c, weight: FontWeight.w500)),
            ],
          ),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (var x = 1.0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, y), Offset((x + 4).clamp(0, size.width - 1), y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
