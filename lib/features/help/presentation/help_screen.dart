import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/risk_level.dart';
import '../../../core/widgets/agent_avatar.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../core/widgets/risk_badge.dart';
import '../../chat/application/chat_controller.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

/// Panduan singkat: perintah `/ikatera` (AGENTS.md §3.1), contoh pertanyaan,
/// arti tingkat persetujuan, dan arti label data. Isi statis; tidak ada API.
///
/// Contoh yang diketuk hanya MENGISI kolom chat (tidak dikirim), jadi tidak
/// memakai kuota harian.
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  static const commands = [
    ('/ikatera', 'Ringkasan semua toko'),
    ('/ikatera@shopee', 'Semua toko di Shopee'),
    ('/ikatera@shopee/TenunMamaRia', 'Satu toko'),
    ('/ikatera@shopee/TenunMamaRia/Selendang Sumba', 'Satu produk'),
  ];

  static const questions = [
    'Berapa omzet Shopee bulan ini?',
    'Ada pesanan baru?',
    'Produk apa yang lagi tren?',
    'Kapan stok selendang habis?',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final secondary = TextStyle(fontSize: 14, color: c.textSecondary);

    void tryInChat(String text) {
      ref.read(chatDraftProvider.notifier).set(text);
      context.go(AppRoutes.chat);
    }

    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.help),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Bantuan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.xs, AppSpacing.m, AppSpacing.xxl),
        children: [
          IkCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AgentAvatar(size: 40),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Asisten toko untuk Shopee, Tokopedia, dan TikTok Shop.',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text('Tanya lewat chat, Ikatera yang cek datanya.', style: secondary),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          _HelpSection(
            icon: FLucideIcons.squareSlash,
            title: 'Perintah cepat',
            children: [
              for (final (cmd, meaning) in commands)
                _TryRow(text: cmd, meaning: meaning, monospace: true, onTap: () => tryInChat(cmd)),
              const SizedBox(height: AppSpacing.xs),
              Text('Nama toko dan produk tidak harus persis.', style: secondary),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          _HelpSection(
            icon: FLucideIcons.messageCircle,
            title: 'Atau tanya biasa',
            children: [
              for (final q in questions) _TryRow(text: q, onTap: () => tryInChat(q)),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          _HelpSection(
            icon: FLucideIcons.hand,
            title: 'Kenapa ada persetujuan?',
            children: [
              for (final (level, meaning) in const [
                (RiskLevel.low, 'Hanya membaca data, langsung jalan.'),
                (RiskLevel.medium, 'Mengubah toko, menunggu kamu setujui.'),
                (RiskLevel.high, 'Berisiko tinggi, kamu konfirmasi dua kali.'),
              ])
                _BadgeRow(badge: RiskBadge(level: level), meaning: meaning),
              const SizedBox(height: AppSpacing.xs),
              Text('Atur batasan dan tingkat otomatis di Aturan toko.', style: secondary),
              const SizedBox(height: AppSpacing.s),
              IkButton(
                variant: IkButtonVariant.outline,
                onPressed: () => context.go(AppRoutes.storeRules),
                icon: FLucideIcons.shieldCheck,
                child: const Text('Buka Aturan toko'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          _HelpSection(
            icon: FLucideIcons.tag,
            title: 'Arti label',
            children: [
              const _BadgeRow(badge: SimulationBadge(), meaning: 'Data toko demo, bukan toko asli.'),
              _BadgeRow(
                // Tanpa tanggal karangan: label contoh menyebut "tanggal unggah".
                badge: IkBadge(icon: FLucideIcons.fileSpreadsheet, label: 'Data impor · tanggal unggah', fg: c.accentText),
                meaning: 'Dari laporan yang kamu unggah. Hanya untuk dilihat.',
              ),
              const _BadgeRow(badge: AiContentBadge(), meaning: 'Teks promosi ditulis AI. Periksa dulu.'),
              const _BadgeRow(badge: EstimateBadge(), meaning: 'Dihitung dari penjualan terakhir, bisa meleset.'),
            ],
          ),
          const SizedBox(height: AppSpacing.l),
          Text(
            'Ikatera bisa keliru. Aksi ke tokomu selalu menunggu persetujuanmu.',
            textAlign: TextAlign.center,
            style: secondary,
          ),
        ],
      ),
    );
  }
}

/// Kartu bagian: IkIconTile + judul, lalu isi.
class _HelpSection extends StatelessWidget {
  const _HelpSection({required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IkCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IkIconTile(icon: icon),
                const SizedBox(width: AppSpacing.s),
                Flexible(
                  child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ...children,
          ],
        ),
      );
}

/// Contoh yang bisa diketuk (≥48dp): mengisi kolom chat lalu pindah ke chat.
class _TryRow extends StatelessWidget {
  const _TryRow({required this.text, required this.onTap, this.meaning, this.monospace = false});

  final String text;
  final String? meaning;
  final bool monospace;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      button: true,
      label: 'Coba di chat: $text${meaning == null ? '' : '. $meaning'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.s),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: IkButton.minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: monospace ? 'monospace' : null,
                          color: monospace ? c.primary : c.textPrimary,
                        ),
                      ),
                      if (meaning != null) Text(meaning!, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(FLucideIcons.arrowUpRight, size: 18, color: c.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge asli + artinya.
class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.badge, required this.meaning});

  final Widget badge;
  final String meaning;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            badge,
            const SizedBox(height: AppSpacing.xxs),
            Text(meaning, style: TextStyle(fontSize: 14, color: context.ikatera.textPrimary)),
          ],
        ),
      );
}
