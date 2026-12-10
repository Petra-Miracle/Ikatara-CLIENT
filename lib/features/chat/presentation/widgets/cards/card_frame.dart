import 'package:flutter/material.dart';

import '../../../../../app/theme.dart';
import '../../../../../core/widgets/data_badges.dart';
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
    final c = context.ikatera;
    final badges = <Widget>[
      ...trailingBadges,
      if (data.importedAt != null) ImportedDataBadge(uploadedAt: data.importedAt!) else if (data.isSimulated) const SimulationBadge(),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: borderColor ?? c.border, width: borderColor == null ? 1 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[Icon(icon, size: 18, color: c.textSecondary), const SizedBox(width: 8)],
                Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 10),
          ],
          child,
          if (badges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: badges),
          ],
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
          Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: c.textSecondary))),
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
