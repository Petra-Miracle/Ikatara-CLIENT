import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../../core/widgets/state_views.dart';
import '../application/imports_controller.dart';
import '../data/imports_repository.dart';
import 'import_review_screen.dart';

/// Mode Impor Laporan (AGENTS.md §2.3): unggah laporan pesanan dari Seller Centre
/// untuk analisis. Data pembeli tidak disimpan; aksi ke toko impor hanya saran manual.
class ImportsScreen extends ConsumerStatefulWidget {
  const ImportsScreen({super.key});

  @override
  ConsumerState<ImportsScreen> createState() => _ImportsScreenState();
}

class _ImportsScreenState extends ConsumerState<ImportsScreen> {
  bool _busy = false;

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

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
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Format template Ikatera'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kalau laporanmu sulit dibaca, salin format ini ke spreadsheet, isi, lalu simpan sebagai .csv.',
                  style: TextStyle(fontSize: 14)),
              const SizedBox(height: 12),
              SelectableText(content, style: const TextStyle(fontSize: 14, fontFamily: 'monospace')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Tutup')),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              _toast('Template disalin.');
            },
            child: const Text('Salin'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final history = ref.watch(importHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Unggah laporan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(importHistoryProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              'Unggah laporan pesanan (.csv atau .xlsx) yang kamu ekspor dari Seller Centre. '
              'Ikatera memakainya untuk menghitung omzet dan perkiraan stok.',
              style: TextStyle(fontSize: 15, color: c.textPrimary),
            ),
            const SizedBox(height: 12),
            _InfoRow(icon: LucideIcons.shieldCheck, text: 'Nama, alamat, dan nomor HP pembeli tidak disimpan.'),
            _InfoRow(icon: LucideIcons.store, text: 'Data masuk ke toko impor tersendiri. Perubahan stok atau harga di toko ini kamu lakukan sendiri di marketplace.'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _pick,
                icon: _busy
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onPrimary))
                    : const Icon(LucideIcons.upload),
                label: Text(_busy ? 'Membaca file...' : 'Pilih file laporan'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(onPressed: _showTemplate, child: const Text('Lihat format template')),
            ),
            const SizedBox(height: 24),
            Text('Riwayat impor', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            switch (history) {
              AsyncData(:final value) when value.isEmpty => const EmptyState(
                  icon: LucideIcons.fileSpreadsheet,
                  title: 'Belum ada laporan',
                  subtitle: 'Laporan yang kamu unggah akan tampil di sini.',
                ),
              AsyncData(:final value) => Column(
                  children: [
                    for (final job in value) ...[_JobTile(job: job), const SizedBox(height: 8)],
                  ],
                ),
              AsyncError(:final error) => ErrorState(
                  title: 'Riwayat belum bisa dimuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(importHistoryProvider),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
            },
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: c.textSecondary))),
        ],
      ),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(job.fileName, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (job.marketplace case final m?) MarketplaceChip(marketplace: m),
              Text(job.storeName, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${job.rowsImported} baris masuk'
            '${job.rowsSkipped > 0 ? ', ${job.rowsSkipped} dilewati' : ''}'
            '${start != null && end != null ? ' · ${formatShortDate(start)} – ${formatShortDate(end)}' : ''}',
            style: TextStyle(fontSize: 14, color: c.textPrimary),
          ),
          const SizedBox(height: 6),
          ImportedDataBadge(uploadedAt: job.createdAt),
        ],
      ),
    );
  }
}
