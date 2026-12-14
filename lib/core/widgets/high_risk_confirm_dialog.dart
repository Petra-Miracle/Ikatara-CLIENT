import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../app/theme.dart';
import 'ik_ui.dart';

/// Dialog konfirmasi KEDUA untuk aksi risiko tinggi (HIGH).
/// Wajib menampilkan dampaknya. Mengembalikan `true` hanya jika penjual
/// menekan "Ya, lanjutkan". Backend tetap mengecek ulang persetujuannya.
Future<bool> showHighRiskConfirmDialog(
  BuildContext context, {
  required String title,
  required String impact,
}) async {
  final c = context.ikatera;
  final result = await showIkDialog<bool>(
    context: context,
    barrierDismissible: false,
    icon: FLucideIcons.shieldAlert,
    iconColor: c.riskHigh,
    title: 'Yakin ingin melanjutkan?',
    body: Builder(
      builder: (context) {
        final c = context.ikatera;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.tint(c.riskHigh), borderRadius: BorderRadius.circular(AppRadius.s)),
              child: Text(impact, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.riskHigh)),
            ),
            const SizedBox(height: 12),
            Text('Aksi ini tidak bisa dibatalkan otomatis.', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
        );
      },
    ),
    actions: (dialog) => [
      IkButton(
        variant: IkButtonVariant.outline,
        onPressed: () => Navigator.of(dialog).pop(false),
        child: const Text('Batal'),
      ),
      IkButton(
        variant: IkButtonVariant.destructive,
        onPressed: () => Navigator.of(dialog).pop(true),
        child: const Text('Ya, lanjutkan'),
      ),
    ],
  );
  return result ?? false;
}
