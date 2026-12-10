import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/state_views.dart';
import '../application/production_controller.dart';
import '../data/production_repository.dart';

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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (value.isEmpty)
                  const EmptyState(
                    icon: LucideIcons.factory,
                    title: 'Belum ada rencana produksi',
                    subtitle: 'Tanya "kapan stok habis?" di chat, lalu simpan rencana dari kartu prediksi.',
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
            title: 'Rencana produksi belum bisa dimuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: () => ref.invalidate(productionPlansProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  static Future<void> _setStatus(BuildContext context, WidgetRef ref, ProductionPlan plan, PlanStatus status) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(productionPlansProvider.notifier).setStatus(plan, status);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('${plan.productName}: ${status.label.toLowerCase()}')));
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e is ApiException ? e.message : 'Gagal mengubah. Coba lagi.')));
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.factory, size: 20, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${plan.quantity} × ${plan.productName}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
                ),
              ),
              _StatusChip(status: plan.status),
            ],
          ),
          const SizedBox(height: 12),
          if (plan.late)
            Text(
              'Terlambat: seharusnya mulai ${formatDayMonth(plan.startBy)}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.riskHigh),
            )
          else
            Text(
              started ? 'Mulai dibuat · target ${formatDayMonth(plan.startBy)}' : 'Mulai paling lambat ${formatDayMonth(plan.startBy)}',
              style: TextStyle(fontSize: 14, color: c.textPrimary),
            ),
          const SizedBox(height: 4),
          Text('Perkiraan siap ${formatDayMonth(plan.readyAt)}', style: TextStyle(fontSize: 14, color: c.textPrimary)),
          if (plan.basis case final basis?) ...[
            const SizedBox(height: 4),
            Text('Perkiraan $basis', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: started
                    ? FilledButton(onPressed: () => onStatus(PlanStatus.done), child: const Text('Tandai selesai'))
                    : FilledButton(onPressed: () => onStatus(PlanStatus.inProgress), child: const Text('Mulai buat')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(onPressed: () => onStatus(PlanStatus.cancelled), child: const Text('Batalkan')),
              ),
            ],
          ),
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
