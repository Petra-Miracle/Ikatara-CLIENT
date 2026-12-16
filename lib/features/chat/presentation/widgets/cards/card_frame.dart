import 'package:flutter/material.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/data_badges.dart';
import '../../../../../core/widgets/ik_ui.dart';
import '../../../data/chat_models.dart';

/// Bingkai kartu data di jawaban agen: judul kecil, isi, lalu penanda sumber
/// data (Mode simulasi / Data impor) di kaki kartu.
class CardFrame extends StatelessWidget {
  const CardFrame({
    super.key,
    required this.data,
    required this.child,
    this.title,
    this.borderColor,
    this.trailingBadges = const [],
  });

  final AgentCard data;
  final String? title;
  final Widget child;
  final Color? borderColor;
  final List<Widget> trailingBadges;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final badges = <Widget>[
      ...trailingBadges,
      if (data.importedAt != null)
        ImportedDataBadge(uploadedAt: data.importedAt!)
      else if (data.isSimulated)
        const SimulationBadge(),
    ];
    return IkCard(
      borderColor: borderColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textSecondary)),
            const SizedBox(height: 8),
          ],
          child,
          if (badges.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 14, runSpacing: 4, children: badges)],
        ],
      ),
    );
  }
}

/// Satu angka ringkas: nilai tebal di atas, label kecil di bawah.
class Metric {
  const Metric(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;
}

/// Deretan 2–3 angka utama berdampingan supaya kartu cepat dipindai.
class MetricStrip extends StatelessWidget {
  const MetricStrip({super.key, required this.metrics});

  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, m) in metrics.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          // Nilai terpanjang (Rupiah, tanggal) selalu di kolom terakhir.
          Expanded(
            flex: i == metrics.length - 1 ? 4 : 3,
            child: Semantics(
              label: '${m.label}: ${m.value}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Teks besar: angka mengecil seperlunya, tidak menimpa kolom sebelah.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      m.value,
                      maxLines: 1,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: m.color ?? c.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(m.label, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
