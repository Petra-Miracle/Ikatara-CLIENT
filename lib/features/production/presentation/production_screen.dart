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
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

/// Rencana produksi yang disimpan dari kartu prediksi (AGENTS.md Alur 6).
/// Tanggal adalah perkiraan dari backend; aplikasi hanya menampilkan.
class ProductionScreen extends ConsumerWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(productionPlansProvider);
    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.production),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Rencana produksi')),
      body: switch (plans) {
        AsyncData(:final value) => RefreshIndicator(
            onRefresh: () => ref.refresh(productionPlansProvider.future),
            child: ListView(
              padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
              children: [
                if (value.isEmpty) ...[
                  // Jarak atas sama dengan layar Persetujuan.
                  const SizedBox(height: AppSpacing.xxl),
                  const EmptyState(
                    icon: FLucideIcons.factory,
                    title: 'Belum ada rencana produksi',
                    subtitle: 'Simpan dari kartu prediksi di chat.',
                  ),
                ] else
                  for (final plan in value) ...[
                    _PlanCard(plan: plan, onStatus: (s) => _setStatus(context, ref, plan, s)),
                    const SizedBox(height: AppSpacing.s),
                  ],
              ],
            ),
          ),
        AsyncError(:final error) => ErrorState(
            title: 'Rencana produksi belum bisa dimuat',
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
    final c = context.ikatara;
    final started = plan.status == PlanStatus.inProgress;
    return IkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kepala: ikon dalam kotak; judul di atas, status di bawahnya supaya
          // nama produk panjang tidak terjepit badge di layar 360dp.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IkIconTile(icon: FLucideIcons.factory, size: 40),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${plan.quantity} × ${plan.productName}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        letterSpacing: -0.2,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    _StatusBadge(status: plan.status),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          if (plan.late)
            _LateNote(text: 'Terlambat · mulai ${formatDayMonth(plan.startBy)}')
          else
            _InfoLine(
              icon: FLucideIcons.calendar,
              text: started
                  ? 'Mulai dibuat · target ${formatDayMonth(plan.startBy)}'
                  : 'Mulai paling lambat ${formatDayMonth(plan.startBy)}',
            ),
          const SizedBox(height: AppSpacing.xxs),
          _InfoLine(icon: FLucideIcons.packageCheck, text: 'Perkiraan siap ${formatDayMonth(plan.readyAt)}'),
          if (plan.basis case final basis?) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text('Perkiraan $basis', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ],
          const SizedBox(height: AppSpacing.s),
          Row(
            children: [
              Expanded(
                child: started
                    ? IkButton(onPressed: () => onStatus(PlanStatus.done), child: const Text('Tandai selesai'))
                    : IkButton(onPressed: () => onStatus(PlanStatus.inProgress), child: const Text('Mulai buat')),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: IkButton(variant: IkButtonVariant.outline, onPressed: () => onStatus(PlanStatus.cancelled), child: const Text('Batalkan')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris tanggal: ikon kecil + teks.
class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: c.textSecondary),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: Text(text, style: TextStyle(fontSize: 14, color: c.textPrimary))),
      ],
    );
  }
}

/// Peringatan terlambat: kotak bertint merah + ikon (tidak hanya warna),
/// sama gayanya dengan catatan error di chat.
class _LateNote extends StatelessWidget {
  const _LateNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: c.tint(c.riskHigh), borderRadius: BorderRadius.circular(AppRadius.s)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(FLucideIcons.triangleAlert, size: 18, color: c.riskHigh),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.riskHigh)),
          ),
        ],
      ),
    );
  }
}

/// Status rencana: ikon + label dalam kapsul (badge bersama).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final PlanStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final (IconData icon, Color fg) = switch (status) {
      PlanStatus.inProgress => (FLucideIcons.hammer, c.riskLow),
      PlanStatus.done => (FLucideIcons.check, c.riskLow),
      PlanStatus.cancelled => (FLucideIcons.x, c.textSecondary),
      PlanStatus.notStarted => (FLucideIcons.clock, c.textSecondary),
    };
    return IkBadge(icon: icon, label: status.label, fg: fg);
  }
}
