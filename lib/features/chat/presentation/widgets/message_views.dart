import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/assets.dart';

import '../../../../app/theme.dart';
import '../../../../core/widgets/agent_avatar.dart';
import '../../../../core/widgets/agent_step_timeline.dart';
import '../../data/chat_models.dart';
import 'cards/card_renderer.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Pesan penjual: gelembung membulat di kanan.
class SellerBubble extends StatelessWidget {
  const SellerBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.userBubble,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppRadius.l),
              topRight: Radius.circular(AppRadius.l),
              bottomLeft: Radius.circular(AppRadius.l),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: SelectableText(text, style: TextStyle(fontSize: 16, color: c.textPrimary, height: 1.45)),
        ),
      ),
    );
  }
}

/// Jawaban agen: TANPA gelembung, penuh lebar, diawali ikon agen kecil.
class AgentMessageView extends StatelessWidget {
  const AgentMessageView({
    super.key,
    required this.message,
    this.actions = const CardActions(),
    this.onFollowUp,
    this.onRetry,
    this.onRepeat,
    this.onFeedback,
    this.showActions = true,
    this.announce = false,
  });

  final ChatMessage message;
  final CardActions actions;
  final ValueChanged<String>? onFollowUp;
  final VoidCallback? onRetry;

  /// "Ulangi jawaban": kirim ulang pertanyaan terakhir.
  final VoidCallback? onRepeat;

  /// Jempol atas/bawah; null = dicabut.
  final ValueChanged<MessageFeedback?>? onFeedback;

  /// Baris ikon (salin, suka, …) cukup di jawaban terakhir supaya chat bersih.
  final bool showActions;

  /// Jawaban terbaru: teksnya diumumkan pembaca layar (live region) saat
  /// muncul, supaya jawaban asinkron tidak lewat begitu saja.
  final bool announce;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Ikon agen + teks di satu baris; tanpa nama supaya langsung ke isi.
        if (message.text != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.only(top: 2), child: AgentAvatar(size: 20)),
              const SizedBox(width: 10),
              // Hanya jawaban terbaru yang live region; pesan lama dibaca biasa.
              Expanded(
                child: Semantics(
                  liveRegion: announce,
                  child: message.failed
                      ? _ErrorNote(text: message.text!)
                      : SelectableText(message.text!, style: Theme.of(context).textTheme.bodyLarge),
                ),
              ),
            ],
          ),
        for (final (i, card) in message.cards.indexed) ...[
          if (i > 0 || message.text != null) const SizedBox(height: AppSpacing.s),
          AgentCardView(card: card, actions: actions),
        ],
        if (message.failed && onRetry != null) ...[
          const SizedBox(height: AppSpacing.xs),
          IkButton(variant: IkButtonVariant.outline, onPressed: onRetry, icon: FLucideIcons.rotateCcw, child: const Text('Coba lagi')),
        ],
        if (message.stepsSummary != null) AgentStatusRow(summary: message.stepsSummary!, steps: message.steps),
        if (showActions && !message.isProactive && !message.failed)
          _ActionRow(
            text: message.text,
            feedback: message.feedback,
            onFeedback: message.canRate ? onFeedback : null,
            onRepeat: onRepeat,
          ),
        if (message.followUps.isNotEmpty)
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final f in message.followUps)
                ActionChip(
                  avatar: Icon(FLucideIcons.chevronRight, size: 16, color: context.ikatara.primary),
                  label: Text(f),
                  onPressed: onFollowUp == null ? null : () => onFollowUp!(f),
                ),
            ],
          ),
      ],
    );
  }
}

/// Pesan agen yang gagal: kotak bernuansa merah dengan ikon, supaya tidak
/// terbaca seperti jawaban biasa.
class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s),
      decoration: BoxDecoration(
        color: c.tint(c.riskHigh),
        borderRadius: BorderRadius.circular(AppRadius.m),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(FLucideIcons.circleAlert, size: 18, color: c.riskHigh),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: SelectableText(text, style: TextStyle(fontSize: 15, color: c.textPrimary, height: 1.45))),
        ],
      ),
    );
  }
}

/// Hanya ikon yang benar-benar bisa dipakai untuk pesan ini yang tampil.
class _ActionRow extends StatelessWidget {
  const _ActionRow({this.text, this.feedback, this.onFeedback, this.onRepeat});

  final String? text;
  final MessageFeedback? feedback;
  final ValueChanged<MessageFeedback?>? onFeedback;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    Widget thumb(MessageFeedback value, IconData icon, String tooltip) => IconButton(
          tooltip: tooltip,
          isSelected: feedback == value,
          icon: Icon(icon, size: 18, color: feedback == value ? c.primary : c.textSecondary),
          onPressed: () => onFeedback!(feedback == value ? null : value),
        );
    return Row(
      children: [
        if (text != null)
          IconButton(
            tooltip: 'Salin',
            icon: Icon(FLucideIcons.copy, size: 18, color: c.textSecondary),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text!));
              showIkToast(context, 'Teks disalin');
            },
          ),
        if (onFeedback != null) ...[
          thumb(MessageFeedback.up, FLucideIcons.thumbsUp, 'Jawaban bagus'),
          thumb(MessageFeedback.down, FLucideIcons.thumbsDown, 'Jawaban kurang tepat'),
        ],
        if (onRepeat != null)
          IconButton(
            tooltip: 'Ulangi jawaban',
            icon: Icon(FLucideIcons.rotateCcw, size: 18, color: c.textSecondary),
            onPressed: onRepeat,
          ),
      ],
    );
  }
}

/// Baris status langkah agen; bisa dibuka menjadi daftar langkah.
class AgentStatusRow extends StatefulWidget {
  const AgentStatusRow({super.key, required this.summary, this.steps = const [], this.working = false});

  final String summary;
  final List<AgentStepView> steps;
  final bool working;

  @override
  State<AgentStatusRow> createState() => _AgentStatusRowState();
}

class _AgentStatusRowState extends State<AgentStatusRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final canOpen = widget.steps.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: canOpen,
          expanded: canOpen ? _open : null,
          // Status "sedang bekerja" diumumkan pembaca layar saat berubah.
          liveRegion: widget.working,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.s),
            onTap: canOpen ? () => setState(() => _open = !_open) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.working) const AgentAvatar(size: 16, working: true) else Icon(FLucideIcons.listChecks, size: 16, color: c.textSecondary),
                  const SizedBox(width: 8),
                  Flexible(child: Text(widget.summary, style: TextStyle(fontSize: 14, color: c.textSecondary))),
                  if (canOpen) Icon(_open ? FLucideIcons.chevronUp : FLucideIcons.chevronDown, size: 16, color: c.textSecondary),
                ],
              ),
            ),
          ),
        ),
        if (_open) Padding(padding: const EdgeInsets.only(left: 4, bottom: 4), child: AgentStepTimeline(steps: widget.steps)),
      ],
    );
  }
}
