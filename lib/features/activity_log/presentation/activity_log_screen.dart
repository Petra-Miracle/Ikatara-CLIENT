import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/application/chat_controller.dart';
import '../application/activity_controller.dart';
import '../data/activity_repository.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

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
      drawer: const AppDrawer(current: AppRoutes.activityLog),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Riwayat aktivitas')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(activityProvider.future),
        child: ListView(
          padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in ActivityFilter.values) ...[
                    ChoiceChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      // Ikon sama dengan ikon keputusan di kartu; centang bawaan
                      // dihilangkan supaya tidak ada dua ikon.
                      avatar: Icon(_filterIcon(f), size: 16, color: context.ikatera.textSecondary),
                      showCheckmark: false,
                      label: Text(f.label, style: const TextStyle(fontSize: 14)),
                      selected: f == selected,
                      onSelected: (_) => controller.setFilter(f),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            switch (activity) {
              AsyncData(:final value) when value.items.isEmpty => const EmptyState(
                  icon: FLucideIcons.history,
                  title: 'Belum ada aktivitas',
                  subtitle: 'Aksi Ikatera tercatat di sini.',
                ),
              AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Dikelompokkan per hari (createdAt dari backend, jam lokal).
                    for (final (day, items) in _groupByDay(value.items)) ...[
                      _DayHeader(label: day),
                      for (final item in items) ...[
                        _ActivityTile(item: item, onUndo: item.canUndo ? () => _undo(context, ref, item) : null),
                        const SizedBox(height: AppSpacing.xs),
                      ],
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
                  title: 'Riwayat belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(activityProvider),
                ),
              _ => const IkListSkeleton(),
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

/// Ikon chip filter = ikon keputusan yang disaring.
IconData _filterIcon(ActivityFilter f) => switch (f) {
      ActivityFilter.actions => FLucideIcons.history,
      ActivityFilter.auto => FLucideIcons.circleCheckBig,
      ActivityFilter.approved => FLucideIcons.thumbsUp,
      ActivityFilter.rejected => FLucideIcons.circleX,
      ActivityFilter.blocked => FLucideIcons.shieldAlert,
    };

/// Judul kelompok hari: "Hari ini", "Kemarin", "10 Des", atau "10 Des 2025"
/// bila bukan tahun ini. [local] = waktu lokal perangkat.
String activityDayLabel(DateTime local, DateTime now) {
  final day = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = (today.difference(day).inHours / 24).round();
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return local.year == now.year ? formatDayMonth(local) : formatShortDate(local);
}

/// Urutan dari backend dipertahankan; item berurutan di hari yang sama
/// masuk satu kelompok.
List<(String, List<ActivityItem>)> _groupByDay(List<ActivityItem> items) {
  final now = DateTime.now();
  final groups = <(String, List<ActivityItem>)>[];
  for (final item in items) {
    final label = activityDayLabel(item.createdAt.toLocal(), now);
    if (groups.isNotEmpty && groups.last.$1 == label) {
      groups.last.$2.add(item);
    } else {
      groups.add((label, [item]));
    }
  }
  return groups;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xxs, AppSpacing.xs, AppSpacing.xxs, AppSpacing.xs),
        child: Semantics(
          header: true,
          child: Text(
            label,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.ikatera.textSecondary),
          ),
        ),
      );
}

/// Ikon, warna, dan label per keputusan.
(IconData, Color, String) decisionStyle(ActivityDecision d, IkateraColors c, {required bool byAgent}) => switch (d) {
      ActivityDecision.autoByRule => (FLucideIcons.circleCheckBig, c.riskLow, 'Otomatis sesuai aturanmu'),
      ActivityDecision.approvedBySeller => (FLucideIcons.thumbsUp, c.primary, 'Kamu setujui'),
      ActivityDecision.rejectedBySeller => (FLucideIcons.circleX, c.textSecondary, 'Kamu tolak'),
      ActivityDecision.blockedByRule => (FLucideIcons.shieldAlert, c.riskHigh, 'Ditolak aturan toko'),
      ActivityDecision.notRequired => (FLucideIcons.bot, c.secondary, 'Dikerjakan Ikatera'),
      ActivityDecision.none => byAgent
          ? (FLucideIcons.bot, c.secondary, 'Dikerjakan Ikatera')
          : (FLucideIcons.user, c.textSecondary, 'Kamu'),
    };

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item, this.onUndo});

  final ActivityItem item;

  /// null = bukan aksi otomatis atau sudah lewat batas waktunya.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final (icon, color, label) = decisionStyle(item.decision, c, byAgent: item.byAgent);
    final local = item.createdAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return IkCard(
      padding: const EdgeInsets.all(AppSpacing.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IkIconTile(icon: icon, color: color, size: 36),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
                const SizedBox(height: 2),
                Text(item.summary, style: TextStyle(fontSize: 15, color: c.textPrimary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Tanggal sudah di judul kelompok; kartu cukup jam.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(FLucideIcons.clock, size: 14, color: c.textSecondary),
                        const SizedBox(width: AppSpacing.xxs),
                        Text('${two(local.hour)}.${two(local.minute)}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
                      ],
                    ),
                    for (final m in item.marketplaces) MarketplaceChip(marketplace: m),
                  ],
                ),
                if (onUndo != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  IkButton(variant: IkButtonVariant.outline, onPressed: onUndo, child: const Text('Batalkan')),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
