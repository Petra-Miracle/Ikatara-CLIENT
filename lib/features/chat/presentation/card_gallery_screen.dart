import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme_mode.dart';
import '../application/chat_controller.dart';
import '../data/fixtures.dart';
import 'chat_screen.dart';
import 'widgets/cards/card_renderer.dart';

/// Galeri semua kartu agen dengan DATA CONTOH (hanya mode debug).
/// Dipakai untuk mengecek tampilan terang/gelap tanpa backend.
class CardGalleryScreen extends ConsumerWidget {
  const CardGalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final offline = ref.watch(offlineProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Galeri kartu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FSwitch(
            label: const Text('Mode gelap'),
            value: dark,
            onChange: (v) => ref.read(themeModeProvider.notifier).set(v ? ThemeMode.dark : ThemeMode.light),
          ),
          const SizedBox(height: 12),
          FSwitch(
            label: const Text('Simulasikan offline'),
            value: offline,
            onChange: (v) => ref.read(offlineProvider.notifier).set(v),
          ),
          if (offline) const OfflineBanner(),
          for (final card in DemoFixtures.allCards()) ...[
            const SizedBox(height: 8),
            Text(card.runtimeType.toString(), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            AgentCardView(card: card),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
