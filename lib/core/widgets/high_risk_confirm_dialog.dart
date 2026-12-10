import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme.dart';

/// Dialog konfirmasi KEDUA untuk aksi risiko tinggi (HIGH).
/// Wajib menampilkan dampaknya. Mengembalikan `true` hanya jika penjual
/// menekan "Ya, lanjutkan". Backend tetap mengecek ulang persetujuannya.
Future<bool> showHighRiskConfirmDialog(
  BuildContext context, {
  required String title,
  required String impact,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final c = context.ikatera;
      return AlertDialog(
        icon: Icon(LucideIcons.shieldAlert, color: c.riskHigh, size: 32),
        title: const Text('Yakin ingin melanjutkan?'),
        content: Column(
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
        ),
        actions: [
          OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: c.riskHigh, foregroundColor: c.onPrimary),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, lanjutkan'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
