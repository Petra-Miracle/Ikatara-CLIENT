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
    final c = context.ikatera;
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
  });

  final ChatMessage message;
  final CardActions actions;
  final ValueChanged<String>? onFollowUp;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AgentAvatar(size: 22),
            const SizedBox(width: AppSpacing.xs),
            Text('Ikatera', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.textPrimary)),
            if (message.isProactive) ...[
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text('· pengingat', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.textSecondary)),
              ),
            ],
          ],
        ),
        if (message.stepsSummary != null) ...[
          const SizedBox(height: 6),
          AgentStatusRow(summary: message.stepsSummary!, steps: message.steps),
        ],
        if (message.text != null) ...[
          const SizedBox(height: AppSpacing.xs),
          if (message.failed)
            _ErrorNote(text: message.text!)
          else
            SelectableText(message.text!, style: Theme.of(context).textTheme.bodyLarge),
        ],
        for (final card in message.cards) ...[
          const SizedBox(height: AppSpacing.s),
          AgentCardView(card: card, actions: actions),
        ],
        if (message.failed && onRetry != null) ...[
          const SizedBox(height: AppSpacing.xs),
          IkButton(variant: IkButtonVariant.outline, onPressed: onRetry, icon: FLucideIcons.rotateCcw, child: const Text('Coba lagi')),
        ],
        if (!message.isProactive) _ActionRow(text: message.text),
        if (message.followUps.isNotEmpty)
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final f in message.followUps)
                ActionChip(
                  avatar: Icon(FLucideIcons.chevronRight, size: 16, color: c.primary),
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
    final c = context.ikatera;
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

class _ActionRow extends StatefulWidget {
  const _ActionRow({this.text});

  final String? text;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  bool? _liked;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    Color tone(bool active) => active ? c.primary : c.textSecondary;
    return Row(
      children: [
        IconButton(
          tooltip: 'Salin',
          icon: Icon(FLucideIcons.copy, size: 18, color: c.textSecondary),
          onPressed: widget.text == null
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: widget.text!));
                  showIkToast(context, 'Teks disalin');
                },
        ),
        IconButton(
          tooltip: 'Jawaban bagus',
          icon: Icon(FLucideIcons.thumbsUp, size: 18, color: tone(_liked == true)),
          onPressed: () => setState(() => _liked = _liked == true ? null : true),
        ),
        IconButton(
          tooltip: 'Jawaban kurang tepat',
          icon: Icon(FLucideIcons.thumbsDown, size: 18, color: tone(_liked == false)),
          onPressed: () => setState(() => _liked = _liked == false ? null : false),
        ),
        IconButton(
          tooltip: 'Ulangi jawaban',
          icon: Icon(FLucideIcons.rotateCcw, size: 18, color: c.textSecondary),
          onPressed: () {},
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
    final c = context.ikatera;
    final canOpen = widget.steps.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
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
        if (_open) Padding(padding: const EdgeInsets.only(left: 4, bottom: 4), child: AgentStepTimeline(steps: widget.steps)),
      ],
    );
  }
}
