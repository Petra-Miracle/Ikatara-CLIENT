import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/marketplace.dart';
import '../../../core/widgets/agent_avatar.dart';
import '../../../core/widgets/data_badges.dart';
import '../application/chat_controller.dart';
import '../data/chat_models.dart';
import '../data/fixtures.dart';
import 'widgets/app_drawer.dart';
import 'widgets/cards/card_renderer.dart';
import 'widgets/chat_input.dart';
import 'widgets/message_views.dart';

/// Layar utama: room chat layar penuh, tanpa bottom navigation
/// (AGENTS.md §11.1 butir 3–4).
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  static const listKey = ValueKey('chat-list');

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  ChatController get _chat => ref.read(chatControllerProvider.notifier);

  void _send(String text) {
    _chat.send(text);
    _scrollToEnd();
  }

  CardActions get _actions => CardActions(
        onStockAnswer: (orderId, answer) {
          _chat.answerStock(orderId, answer);
          _scrollToEnd();
        },
        onApprovalDecision: (id, approved) {
          _chat.decideApproval(id, approved: approved);
          _scrollToEnd();
        },
        onEditApproval: () => _toast('Mengubah rencana akan tersedia saat server siap.'),
        onTrendDraft: (trend) => _send('Buatkan draf produk ${trend.title}'),
        onAlertAction: (alert) => switch (alert.kind) {
          ProactiveAlertKind.lowStock => _send('Kapan stok Selendang Tenun Sumba habis?'),
          _ => _toast('Akan tersedia saat server siap.'),
        },
        onAlertMute: (_) => _toast('Peringatan jenis ini dibisukan 24 jam.'),
        onSavePlan: () => _toast('Rencana produksi disimpan (contoh).'),
        onPreorder: () => _toast('Pre-order perlu persetujuan; akan tersedia saat server siap.'),
        onUndo: () => _toast('Aksi otomatis dibatalkan (contoh).'),
        onEditRule: () => context.push(AppRoutes.storeRules),
        onEditDraft: () => _toast('Edit draf akan tersedia saat server siap.'),
      );

  void _openPlusSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(LucideIcons.shoppingBag),
              title: const Text('Picu pesanan simulasi'),
              subtitle: const Text('Untuk mencoba alur pesanan masuk'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _chat.simulateIncomingOrder();
                _scrollToEnd();
              },
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(LucideIcons.fileSpreadsheet),
              title: const Text('Unggah laporan penjualan'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push(AppRoutes.imports);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final state = ref.watch(chatControllerProvider);
    final offline = ref.watch(offlineProvider);
    final pendingApprovals = [
      for (final m in state.messages)
        for (final card in m.cards)
          if (card is ApprovalCardData && card.state == ApprovalState.pending) card,
    ].length;

    final items = <Widget>[
      if (state.isEmpty) _Greeting(onSuggestion: _send),
      if (state.showGreetingAlerts) AgentMessageView(message: DemoFixtures.greetingAlerts, actions: _actions),
      for (final m in state.messages)
        m.role == ChatRole.seller
            ? SellerBubble(text: m.text ?? '')
            : AgentMessageView(message: m, actions: _actions, onFollowUp: _send),
    ];

    return Scaffold(
      drawer: AppDrawer(pendingApprovals: pendingApprovals),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Buka menu',
            icon: const Icon(LucideIcons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        title: const _ScopeTitle(),
        actions: [
          IconButton(
            tooltip: 'Notifikasi: ${DemoFixtures.proactiveAlerts.alerts.length} baru',
            onPressed: () => _toast('Daftar notifikasi akan tersedia saat server siap.'),
            icon: Badge(
              label: Text('${DemoFixtures.proactiveAlerts.alerts.length}'),
              backgroundColor: c.riskHigh,
              textColor: c.surface,
              child: const Icon(LucideIcons.bell),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              label: 'Akun ${DemoFixtures.sellerName}',
              child: CircleAvatar(
                radius: 18,
                backgroundColor: c.userBubble,
                child: Text('MR', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (offline) const OfflineBanner(),
          Expanded(
            child: ListView.separated(
              key: ChatScreen.listKey,
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 20),
              itemBuilder: (_, i) => items[i],
            ),
          ),
          ChatInput(onSend: _send, onPlus: _openPlusSheet),
        ],
      ),
    );
  }
}

/// "Ikatera" + pemilih cakupan toko ("Semua toko ▾").
class _ScopeTitle extends ConsumerWidget {
  const _ScopeTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatera;
    final scope = ref.watch(storeScopeProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Ikatera', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(width: 4),
        Flexible(
          child: PopupMenuButton<Marketplace?>(
            tooltip: 'Pilih toko',
            initialValue: scope,
            onSelected: (m) => ref.read(storeScopeProvider.notifier).set(m),
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('Semua toko')),
              for (final m in Marketplace.values) PopupMenuItem(value: m, child: Text(m.label)),
            ],
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      scope?.label ?? 'Semua toko',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textSecondary),
                    ),
                  ),
                  Icon(LucideIcons.chevronDown, size: 16, color: c.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sapaan besar + 4 kartu saran (percakapan baru).
class _Greeting extends StatelessWidget {
  const _Greeting({required this.onSuggestion});

  final ValueChanged<String> onSuggestion;

  static const suggestions = [
    (LucideIcons.chartColumn, 'Omzet bulan ini', 'Berapa omzet bulan ini?'),
    (LucideIcons.shoppingBag, 'Ada pesanan baru?', 'Ada pesanan baru?'),
    (LucideIcons.trophy, 'Produk terlaris', 'Produk terlaris apa?'),
    (LucideIcons.trendingUp, 'Lagi tren apa?', 'Lagi tren apa?'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const AgentAvatar(size: 36),
        const SizedBox(height: 16),
        GradientText(
          'Halo, ${DemoFixtures.sellerName}',
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.2),
        ),
        const SizedBox(height: 6),
        Text(
          'Ada yang bisa dibantu untuk tokomu hari ini?',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w300, color: c.textSecondary, height: 1.3),
        ),
        const SizedBox(height: 20),
        // 2×2; tinggi mengikuti isi supaya aman saat teks diperbesar.
        for (var row = 0; row < suggestions.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = row; i < row + 2; i++) ...[
                  if (i > row) const SizedBox(width: 10),
                  Expanded(child: _SuggestionTile(entry: suggestions[i], onTap: onSuggestion)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            const SimulationBadge(),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Data toko di aplikasi ini masih contoh.',
                style: TextStyle(fontSize: 14, color: c.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.entry, required this.onTap});

  final (IconData, String, String) entry;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final (icon, label, prompt) = entry;
    return Material(
      color: c.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.m),
        onTap: () => onTap(prompt),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: c.primary),
              const SizedBox(height: 18),
              Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Banner koneksi putus. Pesan yang sedang diketik tetap tersimpan.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: c.tint(c.riskMedium),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(LucideIcons.wifiOff, size: 18, color: c.riskMedium),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sedang offline. Pesanmu tetap tersimpan.',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.riskMedium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
