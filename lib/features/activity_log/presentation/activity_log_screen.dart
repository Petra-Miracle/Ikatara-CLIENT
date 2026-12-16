import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/application/chat_controller.dart';
import '../application/activity_controller.dart';
import '../data/activity_repository.dart';
import '../../../core/widgets/ik_ui.dart';

/// Riwayat aktivitas (AGENTS.md §15 langkah 7): aksi otomatis vs disetujui vs
/// ditolak, semuanya tercatat. Label selalu teks + ikon, bukan warna saja.
class ActivityLogScreen extends ConsumerWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(activityProvider);
    final controller = ref.read(activityProvider.notifier);
    final selected = activity.value?.filter ?? ActivityFilter.actions;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat aktivitas')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(activityProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in ActivityFilter.values) ...[
                    ChoiceChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(f.label, style: const TextStyle(fontSize: 14)),
                      showCheckmark: false,
                      selected: f == selected,
                      onSelected: (_) => controller.setFilter(f),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            switch (activity) {
              AsyncData(:final value) when value.items.isEmpty => const EmptyState(
                  icon: FLucideIcons.history,
                  title: 'Belum ada aktivitas',
                ),
              AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (day, items) in _byDay(value.items)) ...[
                      IkSectionHeader(day),
                      IkGroup(children: [
                        for (final item in items)
                          _ActivityTile(item: item, onUndo: item.canUndo ? () => _undo(context, ref, item) : null),
                      ]),
                      const SizedBox(height: 20),
                    ],
                    if (value.hasMore)
                      SizedBox(
                        width: double.infinity,
                        child: IkButton(
                          variant: IkButtonVariant.outline,
                          loading: value.loadingMore,
                          onPressed: value.loadingMore
                              ? null
                              : () => controller.loadMore().catchError((Object e) {
                                    if (context.mounted) {
                                      showIkToast(context, e is ApiException ? e.message : 'Belum bisa memuat. Coba lagi.', error: true);
                                    }
                                  }),
                          child: Text(value.loadingMore ? 'Memuat...' : 'Muat lagi'),
                        ),
                      ),
                  ],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Gagal memuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(activityProvider),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
          ],
        ),
      ),
    );
  }
}

/// Pembatalan diputuskan di chat: server mengirim kartu persetujuannya ke sana.
void _undo(BuildContext context, WidgetRef ref, ActivityItem item) {
  if (ref.read(chatControllerProvider).sending) return showIkToast(context, 'Tunggu jawaban di chat selesai dulu.');
  ref.read(chatControllerProvider.notifier).undoAutoAction(item.id, item.summary).ignore();
  context.go(AppRoutes.chat);
}

/// Ikon, warna, dan label per keputusan.
(IconData, Color, String) decisionStyle(ActivityDecision d, IkateraColors c, {required bool byAgent}) => switch (d) {
      ActivityDecision.autoByRule => (FLucideIcons.circleCheckBig, c.riskLow, 'Otomatis sesuai aturanmu'),
      ActivityDecision.approvedBySeller => (FLucideIcons.thumbsUp, c.primary, 'Kamu setujui'),
      ActivityDecision.rejectedBySeller => (FLucideIcons.circleX, c.textSecondary, 'Kamu tolak'),
      ActivityDecision.blockedByRule => (FLucideIcons.shieldAlert, c.riskHigh, 'Ditahan aturan'),
      ActivityDecision.notRequired => (FLucideIcons.bot, c.secondary, 'Ikatera'),
      ActivityDecision.none => byAgent
          ? (FLucideIcons.bot, c.secondary, 'Ikatera')
          : (FLucideIcons.user, c.textSecondary, 'Kamu'),
    };

/// Kelompok per hari (urutan dari server dipertahankan).
List<(String, List<ActivityItem>)> _byDay(List<ActivityItem> items) {
  final groups = <(String, List<ActivityItem>)>[];
  for (final item in items) {
    final day = formatRelativeDay(item.createdAt.toLocal());
    if (groups.isEmpty || groups.last.$1 != day) groups.add((day, []));
    groups.last.$2.add(item);
  }
  return groups;
}

class _ActivityTile extends StatefulWidget {
  const _ActivityTile({required this.item, this.onUndo});

  final ActivityItem item;

  /// null = bukan aksi otomatis atau sudah lewat batas waktunya.
  final VoidCallback? onUndo;

  @override
  State<_ActivityTile> createState() => _ActivityTileState();
}

class _ActivityTileState extends State<_ActivityTile> {
  /// Ringkas dulu; ketuk untuk membaca kalimat lengkap + toko terdampak.
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final item = widget.item;
    final (icon, color, label) = decisionStyle(item.decision, c, byAgent: item.byAgent);
    return IkRow(
      onTap: () => setState(() => _open = !_open),
      leading: IkIconDot(icon: icon, color: color),
      title: item.summary,
      titleMaxLines: _open ? 20 : 2,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
              Text(formatClock(item.createdAt.toLocal())),
            ],
          ),
          if (_open && item.marketplaces.isNotEmpty) Text(item.marketplaces.map((m) => m.label).join(', ')),
          if (widget.onUndo != null) ...[
            const SizedBox(height: 8),
            IkButton(variant: IkButtonVariant.outline, onPressed: widget.onUndo, child: const Text('Batalkan')),
          ],
        ],
      ),
    );
  }
}
