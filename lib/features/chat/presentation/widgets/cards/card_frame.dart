import 'package:flutter/material.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/data_badges.dart';
import '../../../../../core/widgets/ik_ui.dart';
import '../../../data/chat_models.dart';

/// Bingkai kartu data di jawaban agen: judul, badge sumber data, isi.
class CardFrame extends StatelessWidget {
  const CardFrame({
    super.key,
    required this.data,
    required this.child,
    this.title,
    this.icon,
    this.borderColor,
    this.trailingBadges = const [],
  });

  final AgentCard data;
  final String? title;
  final IconData? icon;
  final Widget child;
  final Color? borderColor;
  final List<Widget> trailingBadges;

  @override
  Widget build(BuildContext context) {
    final badges = <Widget>[
      ...trailingBadges,
      if (data.importedAt != null)
        ImportedDataBadge(uploadedAt: data.importedAt!)
      else if (data.isSimulated)
        const SimulationBadge(),
    ];
    return IkCard(
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[IkIconTile(icon: icon!, size: 28), const SizedBox(width: 10)],
                Expanded(
                  child: Padding(
                    // Sejajarkan teks dengan tengah kotak ikon (28dp).
                    padding: EdgeInsets.only(top: icon != null ? 4 : 0),
                    child: Text(title!, style: Theme.of(context).textTheme.titleSmall),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
          if (badges.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 6, runSpacing: 6, children: badges)],
        ],
      ),
    );
  }
}

/// Satu baris "label ........ nilai".
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: valueColor ?? c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu angka ringkas: label kecil di atas, nilai tebal di bawah.
class Metric {
  const Metric(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;
}

/// Deretan 2–3 angka utama berdampingan, pengganti beberapa baris StatRow
/// supaya kartu lebih ringkas dan cepat dipindai.
class MetricStrip extends StatelessWidget {
  const MetricStrip({super.key, required this.metrics});

  final List<Metric> metrics;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.s)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in metrics)
            Expanded(
              child: Semantics(
                label: '${m.label}: ${m.value}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(m.label, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                    const SizedBox(height: 2),
                    // Teks besar: angka mengecil seperlunya, tidak menimpa kolom sebelah.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        m.value,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: m.color ?? c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
