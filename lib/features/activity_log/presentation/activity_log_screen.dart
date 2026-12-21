import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../../core/widgets/state_views.dart';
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
                  subtitle: 'Aksi Ikatera tercatat di sini.',
                ),
              AsyncData(:final value) => Column(
                  children: [
                    for (final item in value.items) ...[_ActivityTile(item: item), const SizedBox(height: 8)],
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
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
          ],
        ),
      ),
    );
  }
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
  const _ActivityTile({required this.item});

  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final (icon, color, label) = decisionStyle(item.decision, c, byAgent: item.byAgent);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.tint(color), shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
                const SizedBox(height: 2),
                Text(item.summary, style: TextStyle(fontSize: 15, color: c.textPrimary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(formatDayMonthTime(item.createdAt.toLocal()), style: TextStyle(fontSize: 14, color: c.textSecondary)),
                    for (final m in item.marketplaces) MarketplaceChip(marketplace: m),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
