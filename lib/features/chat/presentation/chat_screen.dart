import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:forui/forui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/marketplace.dart';
import '../../../core/widgets/agent_avatar.dart';
import '../../../core/network/api_exception.dart';
import '../../approvals/application/approvals_controller.dart';
import '../../approvals/presentation/approval_edit_dialog.dart';
import '../../auth/application/session_controller.dart';
import '../../listing_drafts/presentation/listing_draft_screen.dart';
import '../../production/application/production_controller.dart';
import '../application/alerts_controller.dart';
import '../application/chat_controller.dart';
import '../data/chat_models.dart';
import 'widgets/app_drawer.dart';
import 'widgets/cards/card_renderer.dart';
import 'widgets/cards/order_cards.dart';
import 'widgets/chat_input.dart';
import 'widgets/message_views.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';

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
      final target = _scroll.position.maxScrollExtent;
      // Hormati pengaturan kurangi animasi: lompat langsung, bukan animasi.
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(target);
      } else {
        _scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _toast(String text, {bool error = false}) => showIkToast(context, text, error: error);

  ChatController get _chat => ref.read(chatControllerProvider.notifier);

  void _send(String text) {
    _chat.send(text);
    _scrollToEnd();
  }

  Future<void> _answerStock(StockQuestionCardData card, StockAnswer answer) async {
    int? available;
    if (answer == StockAnswer.partial) {
      available = await showAvailableCountDialog(context, card);
      if (available == null || !mounted) return;
    }
    _scrollToEnd();
    await _chat.answerStock(card, answer, available: available);
  }

  String _errorText(Object error) => error is ApiException ? error.message : 'Gagal. Coba lagi.';

  /// Ketuk peringatan: kirim kalimat aksinya ke agen (agen yang memanggil tool).
  void _actOnAlert(ProactiveAlertItem alert) {
    _send(alert.actionCommand ?? alert.title);
    ref.read(alertsProvider.notifier).markActed(alert).ignore();
  }

  Future<void> _muteAlert(ProactiveAlertItem alert) async {
    try {
      await ref.read(alertsProvider.notifier).mute(alert);
      if (mounted) _toast('Dibisukan 24 jam.');
    } catch (e) {
      if (mounted) _toast(_errorText(e), error: true);
    }
  }

  Future<void> _savePlan(ForecastCardData card) async {
    final productId = card.productId;
    if (productId == null) return _toast('Data contoh tidak bisa disimpan.');
    try {
      final summary = await ref.read(productionPlansProvider.notifier).create(productId);
      if (mounted) _toast(summary);
    } catch (e) {
      if (mounted) _toast(_errorText(e), error: true);
    }
  }

  Future<void> _openDraft(ListingDraftCardData card) async {
    final proposed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ListingDraftScreen(draftId: card.draftId!)),
    );
    if (proposed == true && mounted) _toast('Menunggu persetujuanmu.');
  }

  void _undo(AutoActionCardData card) {
    final id = card.auditLogId;
    if (id == null) return _toast('Data contoh tidak bisa dibatalkan.');
    _chat.undoAutoAction(id, card.text).ignore();
  }

  Future<void> _editApproval(ApprovalCardData card) async {
    final values = await showApprovalEditDialog(context, card);
    if (values != null) await _chat.editApproval(card, values);
  }

  Future<void> _rate(ChatMessage message, MessageFeedback? value) async {
    try {
      await _chat.setFeedback(message, value);
    } catch (e) {
      if (mounted) _toast(_errorText(e), error: true);
    }
  }

  CardActions get _actions => CardActions(
        onStockAnswer: _answerStock,
        onApprovalDecision: (card, approved) => _chat.decideApproval(card, approved: approved),
        onChoice: _send,
        // Agen menulis judul + deskripsi; harga dari data tren (Alur 3).
        onTrendDraft: (trend) => _send('Buatkan draf produk ${trend.title}'),
        onAlertAction: _actOnAlert,
        onAlertMute: _muteAlert,
        onSavePlan: _savePlan,
        onPreorder: _chat.proposePreorder,
        onUndo: _undo,
        onEditApproval: _editApproval,
        onProcessOrder: _chat.askStock,
        onEditRule: () => context.push(AppRoutes.storeRules),
        onEditDraft: _openDraft,
      );

  void _openPlusSheet() {
    final isDemo = ref.read(currentUserProvider)?.isDemo ?? false;
    showIkSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDemo)
              FItem(
                prefix: const Icon(FLucideIcons.shoppingBag),
                title: const Text('Picu pesanan simulasi'),
                onPress: () {
                  Navigator.of(sheetContext).pop();
                  _chat.simulateIncomingOrder();
                },
              ),
            FItem(
              prefix: const Icon(FLucideIcons.fileSpreadsheet),
              title: const Text('Unggah laporan penjualan'),
              onPress: () {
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
    final c = context.ikatara;
    final state = ref.watch(chatControllerProvider);
    final offline = ref.watch(offlineProvider);
    final pendingApprovals = ref.watch(pendingApprovalCountProvider);
    final user = ref.watch(currentUserProvider);
    final alerts = ref.watch(alertsProvider).value ?? const <ProactiveAlertItem>[];
    final draft = ref.watch(chatDraftProvider);
    // Chip saran cepat di atas input: hanya setelah percakapan berjalan, saat
    // input kosong, agen tidak sedang bekerja, dan keyboard tertutup (supaya
    // daftar pesan tidak makin sempit).
    final showQuickPrompts = !state.isEmpty &&
        !state.sending &&
        draft.trim().isEmpty &&
        MediaQuery.viewInsetsOf(context).bottom == 0;

    // Pesan baru (jawaban agen, pesanan masuk) → gulir ke bawah.
    ref.listen(chatControllerProvider.select((s) => (s.messages.length, s.sending)), (previous, next) {
      if (previous != next) _scrollToEnd();
    });

    final lastQuestion = state.messages.where((m) => m.role == ChatRole.seller).lastOrNull?.text;
    final lastId = state.messages.lastOrNull?.id;
    final items = <Widget>[
      if (state.isEmpty) _Greeting(name: user?.name, onSuggestion: _send),
      if (state.loadingHistory) const IkListSkeleton(rows: 3),
      for (final m in state.messages)
        m.role == ChatRole.seller
            ? SellerBubble(text: m.text ?? '')
            : AgentMessageView(
                message: m,
                actions: _actions,
                onFollowUp: _send,
                onRetry: m.failed ? () => _chat.retry(m) : null,
                onFeedback: (value) => _rate(m, value),
                showActions: m.id == lastId && !state.sending,
                announce: m.id == lastId && !state.sending,
                onRepeat: lastQuestion == null ? null : () => _send(lastQuestion),
              ),
      // Peringatan proaktif (Alur 5): agen menyapa duluan, tepat di atas kolom input.
      if (alerts.isNotEmpty)
        AgentMessageView(
          message: ChatMessage(
            id: 'proactive-alerts',
            role: ChatRole.agent,
            text: 'Ada yang perlu kamu cek:',
            cards: [ProactiveAlertsCardData(alerts: alerts)],
            isProactive: true,
          ),
          actions: _actions,
          onFollowUp: _send,
        ),
      if (state.sending) const WorkingStatus(),
    ];

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        leading: const IkMenuButton(),
        titleSpacing: 0,
        title: const _ScopeTitle(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: c.border),
        ),
        actions: [
          IconButton(
            tooltip: pendingApprovals == 0 ? 'Persetujuan' : 'Persetujuan: $pendingApprovals menunggu',
            onPressed: () => context.push(AppRoutes.approvals),
            // Badge Material dipertahankan: Forui 0.25 belum punya badge yang menempel di pojok ikon.
            icon: Badge(
              isLabelVisible: pendingApprovals > 0,
              label: Text('$pendingApprovals'),
              backgroundColor: c.riskHigh,
              textColor: c.surface,
              child: const Icon(FLucideIcons.bell),
            ),
          ),
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Akun ${user.name}',
                padding: EdgeInsets.zero,
                onPressed: () => context.push(AppRoutes.settings),
                icon: FAvatar.raw(
                  size: 36,
                  style: .delta(backgroundColor: c.userBubble),
                  child: Text(user.initials, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary)),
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
              padding: ikPagePadding(context, top: AppSpacing.m, bottom: AppSpacing.l, safeBottom: false),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
              itemBuilder: (_, i) => items[i],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: showQuickPrompts ? _QuickPrompts(onTap: _send) : const SizedBox(width: double.infinity),
          ),
          ChatInput(onSend: _send, onPlus: _openPlusSheet, enabled: !state.sending),
        ],
      ),
    );
  }
}

/// Status saat agen bekerja. Setelah [slowAfter] teksnya berganti supaya penjual
/// tahu aplikasi tidak macet (agen bisa butuh beberapa panggilan AI).
class WorkingStatus extends StatefulWidget {
  const WorkingStatus({super.key});

  static const slowAfter = Duration(seconds: 10);
  static const workingText = 'Ikatara sedang bekerja...';
  static const slowText = 'Masih memproses, tunggu sebentar...';

  @override
  State<WorkingStatus> createState() => _WorkingStatusState();
}

class _WorkingStatusState extends State<WorkingStatus> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(WorkingStatus.slowAfter, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AgentStatusRow(summary: _slow ? WorkingStatus.slowText : WorkingStatus.workingText, working: true);
}

/// "Ikatara" + pemilih cakupan toko berbentuk chip ("Semua toko ▾").
class _ScopeTitle extends ConsumerWidget {
  const _ScopeTitle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
    final scope = ref.watch(storeScopeProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // HP kecil + teks besar: keduanya boleh menyempit, pemilih toko diutamakan.
        Flexible(
          flex: 2,
          child: Text(
            'Ikatara',
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          flex: 3,
          child: PopupMenuButton<Marketplace?>(
            tooltip: 'Pilih toko',
            initialValue: scope,
            onSelected: (m) => ref.read(storeScopeProvider.notifier).set(m),
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('Semua toko')),
              for (final m in Marketplace.values) PopupMenuItem(value: m, child: Text(m.label)),
            ],
            // Area sentuh 48dp, chip yang terlihat 36dp.
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: c.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(FLucideIcons.store, size: 16, color: c.textSecondary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        scope?.label ?? 'Semua toko',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(FLucideIcons.chevronDown, size: 16, color: c.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Sapaan besar + 4 kartu saran 2×2 (percakapan baru).
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, required this.onSuggestion});

  final String? name;
  final ValueChanged<String> onSuggestion;

  /// (ikon, label, perintah yang dikirim, keterangan singkat).
  static const suggestions = [
    (FLucideIcons.chartColumn, 'Omzet bulan ini', 'Berapa omzet bulan ini?', 'Ringkasan penjualan'),
    (FLucideIcons.shoppingBag, 'Pesanan baru', 'Ada pesanan baru?', 'Cek & proses pesanan'),
    (FLucideIcons.trophy, 'Produk terlaris', 'Produk terlaris apa?', 'Peringkat penjualan'),
    (FLucideIcons.trendingUp, 'Lagi tren apa?', 'Lagi tren apa?', 'Ide produk dari pasar'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    Widget pair(int a, int b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _SuggestionCard(entry: suggestions[a], onTap: onSuggestion)),
              const SizedBox(width: AppSpacing.s),
              Expanded(child: _SuggestionCard(entry: suggestions[b], onTap: onSuggestion)),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xl),
        GradientText(
          name == null ? 'Halo!' : 'Halo, $name',
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.6),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Mau cek apa hari ini?',
          style: TextStyle(fontSize: 17, color: c.textSecondary, height: 1.4),
        ),
        const SizedBox(height: AppSpacing.xl),
        pair(0, 1),
        const SizedBox(height: AppSpacing.s),
        pair(2, 3),
      ],
    );
  }
}

/// Kartu saran: ikon dalam kotak, label tebal, keterangan singkat.
class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.entry, required this.onTap});

  final (IconData, String, String, String) entry;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final (icon, label, prompt, hint) = entry;
    final radius = BorderRadius.circular(AppRadius.m);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: c.cardShadow),
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: c.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onTap(prompt),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IkIconTile(icon: icon),
                const SizedBox(height: AppSpacing.s),
                Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary, height: 1.3)),
                const SizedBox(height: 2),
                Text(hint, style: TextStyle(fontSize: 14, color: c.textSecondary, height: 1.35)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip saran cepat di atas kolom input (setelah percakapan berjalan).
/// Labelnya sengaja berbeda dari kartu sapaan supaya tidak terbaca ganda.
class _QuickPrompts extends StatelessWidget {
  const _QuickPrompts({required this.onTap});

  final ValueChanged<String> onTap;

  static const prompts = [
    (FLucideIcons.chartColumn, 'Ringkas omzet', 'Berapa omzet bulan ini?'),
    (FLucideIcons.shoppingBag, 'Cek pesanan', 'Ada pesanan baru?'),
    (FLucideIcons.package, 'Cek stok', 'Produk apa yang stoknya menipis?'),
    (FLucideIcons.trophy, 'Produk laris', 'Produk terlaris apa?'),
    (FLucideIcons.trendingUp, 'Tren pasar', 'Lagi tren apa?'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.s, 4, AppSpacing.s, 4),
        itemCount: prompts.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (_, i) {
          final (icon, label, prompt) = prompts[i];
          return Material(
            color: c.surface,
            shape: StadiumBorder(side: BorderSide(color: c.border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(prompt),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: c.primary),
                    const SizedBox(width: 6),
                    Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Banner koneksi putus. Pesan yang sedang diketik tetap tersimpan.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: c.tint(c.riskMedium),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(FLucideIcons.wifiOff, size: 18, color: c.riskMedium),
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
