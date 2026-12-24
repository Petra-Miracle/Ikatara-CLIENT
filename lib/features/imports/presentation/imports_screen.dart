import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../../core/widgets/state_views.dart';
import '../application/imports_controller.dart';
import '../data/imports_repository.dart';
import 'import_review_screen.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

/// Mode Impor Laporan (AGENTS.md §2.3): unggah laporan pesanan dari Seller Centre
/// untuk analisis. Data pembeli tidak disimpan; aksi ke toko impor hanya saran manual.
class ImportsScreen extends ConsumerStatefulWidget {
  const ImportsScreen({super.key});

  @override
  ConsumerState<ImportsScreen> createState() => _ImportsScreenState();
}

class _ImportsScreenState extends ConsumerState<ImportsScreen> {
  bool _busy = false;

  void _toast(String text) => showIkToast(context, text);

  Future<void> _pick() async {
    final ReportFile? file;
    try {
      file = await ref.read(reportFilePickerProvider)();
    } catch (_) {
      _toast('File tidak bisa dibuka. Coba pilih lagi.');
      return;
    }
    if (file == null || !mounted) return;
    final problem = checkReportFile(file);
    if (problem != null) return _toast(problem);

    setState(() => _busy = true);
    try {
      final preview = await ref.read(importsRepositoryProvider).preview(file);
      if (!mounted) return;
      final result = await Navigator.of(context).push<ImportResult>(
        MaterialPageRoute(builder: (_) => ImportReviewScreen(file: file!, preview: preview)),
      );
      if (result != null) ref.invalidate(importHistoryProvider);
    } catch (e) {
      if (mounted) _toast(e is ApiException ? e.message : 'File belum bisa dibaca. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showTemplate() async {
    String content;
    try {
      content = await ref.read(importsRepositoryProvider).template();
    } catch (e) {
      return _toast(e is ApiException ? e.message : 'Template belum bisa dimuat.');
    }
    if (!mounted) return;
    await showIkDialog<void>(
      context: context,
      title: 'Format template Ikatara',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Salin ke spreadsheet, isi, simpan sebagai .csv.',
              style: TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          SelectableText(content, style: const TextStyle(fontSize: 14, fontFamily: 'monospace')),
        ],
      ),
      actions: (dialogContext) => [
          IkButton(variant: IkButtonVariant.ghost, onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Tutup')),
          IkButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              _toast('Template disalin.');
            },
            child: const Text('Salin'),
          ),
        ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(importHistoryProvider);
    return Scaffold(
      drawer: const AppDrawer(current: AppRoutes.imports),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Unggah laporan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(importHistoryProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.m, AppSpacing.xs, AppSpacing.m, AppSpacing.xxl),
          children: [
            // Kartu pembuka: jenis file, jaminan privasi, dan kedua tombol.
            IkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const IkIconTile(icon: FLucideIcons.fileSpreadsheet, size: 40),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: Text(
                          'Laporan .csv / .xlsx dari Seller Centre.',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.ikatera.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s),
                  _InfoRow(
                    icon: FLucideIcons.shieldCheck,
                    color: context.ikatera.riskLow,
                    text: 'Nama, alamat, dan nomor HP pembeli tidak disimpan.',
                  ),
                  const SizedBox(height: AppSpacing.m),
                  IkButton(
                    onPressed: _pick,
                    loading: _busy,
                    icon: FLucideIcons.upload,
                    child: Text(_busy ? 'Membaca file...' : 'Pilih file laporan'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  IkButton(variant: IkButtonVariant.outline, onPressed: _showTemplate, child: const Text('Lihat format template')),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                const IkIconTile(icon: FLucideIcons.history),
                const SizedBox(width: AppSpacing.s),
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text('Riwayat impor', style: Theme.of(context).textTheme.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            switch (history) {
              AsyncData(:final value) when value.isEmpty => const EmptyState(
                  icon: FLucideIcons.fileSpreadsheet,
                  title: 'Belum ada laporan',
                  subtitle: 'Riwayat unggahan muncul di sini.',
                ),
              AsyncData(:final value) => Column(
                  children: [
                    for (final job in value) ...[_JobTile(job: job), const SizedBox(height: AppSpacing.s)],
                  ],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Riwayat belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(importHistoryProvider),
                ),
              // Jarak vertikal sama dengan EmptyState/ErrorState supaya layar tidak melompat.
              _ => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: IkProgress()),
                ),
            },
          ],
        ),
      ),
    );
  }
}

/// Baris ikon kecil + teks. [color] = warna ikon (default abu-abu).
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: color ?? c.textSecondary),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: c.textSecondary))),
      ],
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job});

  final ImportJob job;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final start = job.periodStart;
    final end = job.periodEnd;
    return IkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IkIconTile(icon: FLucideIcons.fileSpreadsheet, size: 36),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(job.fileName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (job.marketplace case final m?) MarketplaceChip(marketplace: m),
              Text(job.storeName, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(FLucideIcons.rows3, size: 18, color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${job.rowsImported} baris masuk'
                  '${job.rowsSkipped > 0 ? ', ${job.rowsSkipped} dilewati' : ''}'
                  '${start != null && end != null ? ' · ${formatShortDate(start)} – ${formatShortDate(end)}' : ''}',
                  style: TextStyle(fontSize: 14, color: c.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ImportedDataBadge(uploadedAt: job.createdAt),
        ],
      ),
    );
  }
}
