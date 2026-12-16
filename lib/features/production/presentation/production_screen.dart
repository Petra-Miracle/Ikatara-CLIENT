import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../application/production_controller.dart';
import '../data/production_repository.dart';
import '../../../core/widgets/ik_ui.dart';

/// Rencana produksi yang disimpan dari kartu prediksi (AGENTS.md Alur 6).
/// Tanggal adalah perkiraan dari backend; aplikasi hanya menampilkan.
class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(productionPlansProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Rencana produksi')),
      body: switch (plans) {
        AsyncData(:final value) => RefreshIndicator(
            onRefresh: () => ref.refresh(productionPlansProvider.future),
            child: ListView(
              padding: ikPagePadding(context),
              children: [
                if (value.isEmpty)
                  const EmptyState(
                    icon: FLucideIcons.factory,
                    title: 'Belum ada rencana',
                    subtitle: 'Simpan dari kartu prediksi di chat',
                  )
                else
                  for (final plan in value) ...[
                    _PlanCard(plan: plan, onStatus: (s) => _setStatus(context, ref, plan, s)),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        AsyncError(:final error) => ErrorState(
            title: 'Gagal memuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: () => ref.invalidate(productionPlansProvider),
          ),
        _ => const IkPageSkeleton(),
      },
    );
  }

  static Future<void> _setStatus(BuildContext context, WidgetRef ref, ProductionPlan plan, PlanStatus status) async {
    try {
      await ref.read(productionPlansProvider.notifier).setStatus(plan, status);
      if (context.mounted) showIkToast(context, '${plan.productName}: ${status.label.toLowerCase()}');
    } catch (e) {
      if (context.mounted) showIkToast(context, e is ApiException ? e.message : 'Gagal mengubah. Coba lagi.', error: true);
    }
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.onStatus});

  final ProductionPlan plan;
  final ValueChanged<PlanStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final started = plan.status == PlanStatus.inProgress;
    return IkCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${plan.quantity} × ${plan.productName}',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.3, color: c.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: plan.status),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DateStat(
                  label: plan.late ? 'Terlambat' : 'Mulai',
                  date: formatDayMonth(plan.startBy),
                  color: plan.late ? c.riskHigh : null,
                ),
              ),
              Icon(FLucideIcons.arrowRight, size: 18, color: c.textSecondary),
              const SizedBox(width: 16),
              Expanded(child: _DateStat(label: 'Perkiraan siap', date: formatDayMonth(plan.readyAt))),
            ],
          ),
          if (plan.basis case final basis?) ...[
            const SizedBox(height: 10),
            Text('Dasar: ${basis.replaceFirst('berdasarkan ', '')}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: started
                    ? IkButton(onPressed: () => onStatus(PlanStatus.done), child: const Text('Selesai'))
                    : IkButton(onPressed: () => onStatus(PlanStatus.inProgress), child: const Text('Mulai buat')),
              ),
              const SizedBox(width: 8),
              IkButton(variant: IkButtonVariant.ghost, onPressed: () => onStatus(PlanStatus.cancelled), child: const Text('Batalkan')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tanggal tebal + label kecil (pola yang sama dengan angka di kartu chat).
class _DateStat extends StatelessWidget {
  const _DateStat({required this.label, required this.date, this.color});

  final String label;
  final String date;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      label: '$label $date',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(date, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color ?? c.textPrimary)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 14, color: color ?? c.textSecondary)),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final PlanStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final color = status == PlanStatus.inProgress ? c.riskLow : c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(AppRadius.s)),
      child: Text(status.label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
