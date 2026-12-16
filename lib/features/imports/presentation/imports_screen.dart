import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/marketplace_chip.dart';
import '../../../core/widgets/state_views.dart';
import '../application/imports_controller.dart';
import '../data/imports_repository.dart';
import 'import_review_screen.dart';
import '../../../core/widgets/ik_ui.dart';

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
      title: 'Contoh format',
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
      appBar: AppBar(title: const Text('Unggah laporan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(importHistoryProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            IkCard(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: IkIconDot(icon: FLucideIcons.fileSpreadsheet, color: context.ikatera.primary, size: 56),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'File .csv / .xlsx dari Seller Centre',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.ikatera.textPrimary),
                  ),
                  const SizedBox(height: 16),
                  IkButton(
                    onPressed: _pick,
                    loading: _busy,
                    icon: FLucideIcons.upload,
                    child: Text(_busy ? 'Membaca file...' : 'Pilih file'),
                  ),
                  IkButton(variant: IkButtonVariant.ghost, onPressed: _showTemplate, child: const Text('Lihat contoh format')),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(FLucideIcons.shieldCheck, size: 16, color: context.ikatera.positive),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Data pembeli tidak disimpan', style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const IkSectionHeader('Riwayat'),
            switch (history) {
              AsyncData(:final value) when value.isEmpty => const EmptyState(
                  icon: FLucideIcons.fileSpreadsheet,
                  title: 'Belum ada laporan',
                ),
              AsyncData(:final value) => IkGroup(children: [for (final job in value) _JobTile(job: job)]),
              AsyncError(:final error) => ErrorState(
                  title: 'Gagal memuat',
                  subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
                  onRetry: () => ref.invalidate(importHistoryProvider),
                ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: IkProgress())),
            },
          ],
        ),
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  const _JobTile({required this.job});

  final ImportJob job;

  @override
  Widget build(BuildContext context) => IkRow(
    title: job.storeName,
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MarketplaceLine(
          marketplace: job.marketplace,
          parts: ['${job.rowsImported} baris', if (job.rowsSkipped > 0) '${job.rowsSkipped} dilewati'],
        ),
        const SizedBox(height: 4),
        ImportedDataBadge(uploadedAt: job.createdAt),
      ],
    ),
  );
}
