import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../chat/application/chat_controller.dart';

/// Bantuan = contoh yang bisa langsung dicoba, bukan halaman bacaan.
/// Ketuk contoh → kalimatnya terisi di kolom chat (belum dikirim).
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  static const _examples = [
    (FLucideIcons.chartColumn, 'Berapa omzet bulan ini?'),
    (FLucideIcons.shoppingBag, 'Ada pesanan baru?'),
    (FLucideIcons.package, 'Kapan stok selendang habis?'),
    (FLucideIcons.trendingUp, 'Lagi tren apa?'),
    (FLucideIcons.store, '/ikatera@shopee'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const IkSectionHeader('Coba tanya'),
          IkGroup(
            children: [
              for (final (icon, text) in _examples)
                IkRow(
                  leading: Icon(icon, size: 20, color: c.primary),
                  title: text,
                  trailing: Icon(FLucideIcons.arrowUpRight, size: 18, color: c.textSecondary),
                  onTap: () {
                    ref.read(chatDraftProvider.notifier).set(text);
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
