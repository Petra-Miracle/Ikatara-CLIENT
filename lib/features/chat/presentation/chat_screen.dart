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
import '../../approvals/presentation/approval_edit_dialog.dart';
import '../../auth/application/session_controller.dart';
import '../../listing_drafts/presentation/listing_draft_screen.dart';
import '../../production/application/production_controller.dart';
import '../application/alerts_controller.dart';
import '../application/chat_controller.dart';
import '../application/live_steps.dart';
import '../application/thinking_preview.dart';
import '../data/card_mapper.dart';
import '../data/chat_models.dart';
import 'widgets/app_drawer.dart';
import 'widgets/cards/card_renderer.dart';
import 'widgets/cards/order_cards.dart';
import 'widgets/chat_input.dart';
import 'widgets/ikatara_thinking_indicator.dart';
import 'widgets/plus_menu.dart';
import 'widgets/message_views.dart';
import 'widgets/notifications_sheet.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';

/// Layar utama: room chat layar penuh, tanpa bottom navigation
/// (AGENTS.md §11.1 butir 3–4).
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  /// Pesan singkat saat peringatan proaktif baru masuk ke lonceng.
  static const newAlertText = 'Ada notifikasi baru';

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

  /// Pesan "Ada notifikasi baru" + tombol "Lihat" yang langsung membuka
  /// lonceng (toast muncul di atas, menutupi lonceng).
  void _toastNewAlert() {
    final c = context.ikatara;
    showFToast(
      context: context,
      title: const Text(ChatScreen.newAlertText),
      duration: const Duration(seconds: 5),
      suffixBuilder: (_, entry) => TextButton(
        onPressed: () {
          entry.dismiss();
          _openNotifications();
        },
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
          foregroundColor: c.primary,
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: const Text('Lihat'),
      ),
    );
  }

  void _openNotifications() => showNotificationsSheet(context, onAction: _actOnAlert, onMute: _muteAlert);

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

  /// Menu "+" di atas kolom ketik. Hanya berisi aksi yang benar-benar jalan.
  void _openPlusMenu(Rect anchor) {
    final isDemo = ref.read(currentUserProvider)?.isDemo ?? false;
    showPlusMenu(context, anchor: anchor, items: [
      PlusMenuItem(
        icon: FLucideIcons.fileUp,
        label: 'Unggah laporan penjualan',
        onTap: () => context.push(AppRoutes.imports),
      ),
      null,
      PlusMenuItem(
        icon: FLucideIcons.squareSlash,
        label: 'Perintah /ikatara',
        // Isi kolom ketik; autocomplete marketplace → toko → produk muncul.
        onTap: () => ref.read(chatDraftProvider.notifier).set('/ikatara@'),
      ),
      if (isDemo)
        PlusMenuItem(
          icon: FLucideIcons.shoppingBag,
          label: 'Picu pesanan simulasi',
          onTap: _chat.simulateIncomingOrder,
        ),
    ]).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final state = ref.watch(chatControllerProvider);
    final offline = ref.watch(offlineProvider);
    final notifications = ref.watch(notificationCountProvider);
    final user = ref.watch(currentUserProvider);
    final draft = ref.watch(chatDraftProvider);
    // Chip saran cepat di atas input: saat input kosong, agen tidak sedang
    // bekerja, dan keyboard tertutup (supaya daftar pesan tidak makin sempit).
    // Percakapan baru memakai saran pembuka, setelahnya saran lanjutan.
    final showQuickPrompts = !state.sending &&
        draft.trim().isEmpty &&
        MediaQuery.viewInsetsOf(context).bottom == 0;

    // Pesan baru (jawaban agen, pesanan masuk) → gulir ke bawah.
    // Peringatan baru masuk (SSE alert.created / muat ulang): beri tahu singkat,
    // isinya ada di lonceng. Pemuatan pertama dan peringatan yang sama tidak diberi tahu.
    ref.listen(alertsProvider, (previous, next) {
      final before = previous?.value;
      final after = next.value;
      if (before == null || after == null) return;
      final known = {for (final a in before) a.sameAsKey};
      if (after.any((a) => !known.contains(a.sameAsKey))) _toastNewAlert();
    });

    ref.listen(chatControllerProvider.select((s) => (s.messages.length, s.sending)), (previous, next) {
      if (previous != next) _scrollToEnd();
    });

    final lastQuestion = state.messages.where((m) => m.role == ChatRole.seller).lastOrNull?.text;
    final lastId = state.messages.lastOrNull?.id;
    // Percakapan baru tanpa apa pun untuk ditampilkan: sapaan di tengah layar.
    final centeredGreeting = state.isEmpty && !state.loadingHistory && !state.sending;
    final items = <Widget>[
      if (state.isEmpty && !centeredGreeting) _Greeting(name: user?.name),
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
      // Peringatan proaktif (Alur 5) ada di lonceng notifikasi, bukan di chat.
      if (state.sending) WorkingStatus(prompt: lastQuestion),
    ];

    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leadingWidth: 60,
        leading: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.only(left: AppSpacing.s),
            child: _RoundButton(
              tooltip: 'Buka menu',
              icon: const Icon(FLucideIcons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
        titleSpacing: 0,
        centerTitle: true,
        title: const _ScopeTitle(),
        actions: [
          const SizedBox(width: AppSpacing.xxs),
          _RoundButton(
            tooltip: notifications == 0 ? 'Notifikasi' : 'Notifikasi: $notifications baru',
            onPressed: _openNotifications,
            // Badge Material dipertahankan: Forui 0.25 belum punya badge yang menempel di pojok ikon.
            icon: Badge(
              isLabelVisible: notifications > 0,
              label: Text(notifications > 99 ? '99+' : '$notifications'),
              backgroundColor: c.riskHigh,
              textColor: c.surface,
              child: const Icon(FLucideIcons.bell),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (user != null)
            _RoundButton(
              tooltip: 'Akun ${user.name}',
              onPressed: () => context.push(AppRoutes.settings),
              icon: Text(user.initials, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
            ),
          const SizedBox(width: AppSpacing.s),
        ],
      ),
      body: Column(
        children: [
          if (offline) const OfflineBanner(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => ListView.separated(
                key: ChatScreen.listKey,
                controller: _scroll,
                padding: ikPagePadding(context, top: AppSpacing.m, bottom: AppSpacing.l, safeBottom: false),
                itemCount: centeredGreeting ? 1 : items.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
                itemBuilder: (_, i) => centeredGreeting
                    // Sapaan tepat di tengah area kosong; tetap bisa digulir
                    // bila teks diperbesar atau HP mendatar.
                    ? ConstrainedBox(
                        constraints: BoxConstraints(minHeight: (box.maxHeight - AppSpacing.m - AppSpacing.l).clamp(0, double.infinity)),
                        child: Center(child: _Greeting(name: user?.name, centered: true)),
                      )
                    : items[i],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: showQuickPrompts
                ? _QuickPrompts(prompts: state.isEmpty ? _QuickPrompts.starters : _QuickPrompts.followUps, onTap: _send)
                : const SizedBox(width: double.infinity),
          ),
          ChatInput(onSend: _send, onPlus: _openPlusMenu, enabled: !state.sending),
        ],
      ),
    );
  }
}

/// Status saat agen bekerja: animasi "berpikir" ([IkataraThinkingIndicator]).
/// Setelah [skeletonAfter] muncul kerangka jawaban; setelah [slowAfter] teksnya
/// berganti supaya penjual tahu aplikasi tidak macet (agen bisa butuh
/// beberapa panggilan AI).
/// Bentuk kerangka mengikuti kalimat penjual ([thinkingPreviewFor]): sapaan
/// tanpa kerangka, pertanyaan omzet = kerangka grafik, dst.
class WorkingStatus extends ConsumerStatefulWidget {
  const WorkingStatus({super.key, this.prompt});

  /// Kalimat terakhir penjual yang sedang dijawab.
  final String? prompt;

  static const skeletonAfter = Duration(seconds: 3);
  static const slowAfter = Duration(seconds: 10);
  static const workingText = 'Ikatara sedang berpikir';
  static const slowText = 'Masih memproses, tunggu sebentar';

  @override
  ConsumerState<WorkingStatus> createState() => _WorkingStatusState();
}

class _WorkingStatusState extends ConsumerState<WorkingStatus> {
  final _timers = <Timer>[];
  bool _skeleton = false;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timers
      ..add(Timer(WorkingStatus.skeletonAfter, () => setState(() => _skeleton = true)))
      ..add(Timer(WorkingStatus.slowAfter, () => setState(() => _slow = true)));
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Langkah nyata dari backend (SSE agent.step live); kosong = fase berpikir saja.
    final steps = ref.watch(liveAgentStepsProvider);
    return IkataraThinkingIndicator(
      status: _slow ? WorkingStatus.slowText : WorkingStatus.workingText,
      steps: [for (final s in steps) ThinkingStep(label: agentStepTitle(s.toolName), done: true)],
      showSkeleton: _skeleton,
      preview: thinkingPreviewFor(widget.prompt),
    );
  }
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

/// Sapaan percakapan baru: ikon agen + satu kalimat, tanpa teks lain
/// (gaya layar awal aplikasi chat AI). Saran pembuka ada di chip atas input.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, this.centered = false});

  final String? name;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          const AgentAvatar(size: 44),
          const SizedBox(height: AppSpacing.m),
          Text(
            name == null ? 'Halo!' : 'Halo, $name',
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.2,
              letterSpacing: -0.5,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol ikon bulat berlatar lembut untuk top bar (area sentuh 48dp).
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: icon,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        backgroundColor: c.surfaceMuted,
        foregroundColor: c.textPrimary,
        shape: const CircleBorder(),
      ),
    );
  }
}

/// Chip saran cepat di atas kolom input.
class _QuickPrompts extends StatelessWidget {
  const _QuickPrompts({required this.prompts, required this.onTap});

  final List<(IconData, String, String)> prompts;
  final ValueChanged<String> onTap;

  /// Percakapan baru: (ikon, label, perintah yang dikirim).
  static const starters = [
    (FLucideIcons.chartColumn, 'Omzet bulan ini', 'Berapa omzet bulan ini?'),
    (FLucideIcons.shoppingBag, 'Pesanan baru', 'Ada pesanan baru?'),
    (FLucideIcons.trophy, 'Produk terlaris', 'Produk terlaris apa?'),
    (FLucideIcons.trendingUp, 'Lagi tren apa?', 'Lagi tren apa?'),
  ];

  /// Setelah percakapan berjalan.
  static const followUps = [
    (FLucideIcons.chartColumn, 'Ringkas omzet', 'Berapa omzet bulan ini?'),
    (FLucideIcons.shoppingBag, 'Cek pesanan', 'Ada pesanan baru?'),
    (FLucideIcons.package, 'Cek stok', 'Produk apa yang stoknya menipis?'),
    (FLucideIcons.trophy, 'Produk laris', 'Produk terlaris apa?'),
    (FLucideIcons.trendingUp, 'Tren pasar', 'Lagi tren apa?'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    Widget chip((IconData, String, String) entry) {
      final (icon, label, prompt) = entry;
      return Material(
        color: c.surface,
        shape: StadiumBorder(side: BorderSide(color: c.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onTap(prompt),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: c.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Satu baris (tinggi tetap 56) supaya tidak mendesak daftar pesan di HP kecil.
    // Row biasa, bukan ListView: hanya 4–5 chip dan semuanya selalu dibangun.
    return SizedBox(
      height: 56,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppSpacing.s, 4, AppSpacing.s, 4),
        child: Row(
          children: [
            for (final (i, p) in prompts.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              chip(p),
            ],
          ],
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
