import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/marketplace.dart';
import '../../../core/network/api_exception.dart';
import '../application/imports_controller.dart';
import '../data/imports_repository.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/ik_ui.dart';

/// Konfirmasi sebelum impor: toko tujuan + pemetaan kolom (AGENTS.md §2.3 butir 2).
/// Kolom data pembeli tidak bisa dipilih. Mengembalikan [ImportResult] bila berhasil.
class ImportReviewScreen extends ConsumerStatefulWidget {
  const ImportReviewScreen({super.key, required this.file, required this.preview});

  final ReportFile file;
  final ImportPreview preview;

  @override
  ConsumerState<ImportReviewScreen> createState() => _ImportReviewScreenState();
}

class _ImportReviewScreenState extends ConsumerState<ImportReviewScreen> {
  late final Map<String, String> _mapping = Map.of(widget.preview.mapping);
  /// Dicatat sekali di awal supaya tampilan tidak berpindah saat memilih kolom.
  late final bool _startedComplete;
  final _storeName = TextEditingController();
  Marketplace? _marketplace;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startedComplete = _missing.isEmpty;
    _storeName.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _storeName.dispose();
    super.dispose();
  }

  List<String> get _missing => missingImportFields(_mapping, widget.preview.fields);

  bool get _canSubmit => !_submitting && _missing.isEmpty && _marketplace != null && _storeName.text.trim().length >= 2;

  void _setField(String key, String? header) => setState(() {
        // Satu kolom hanya untuk satu field.
        if (header != null) _mapping.removeWhere((k, v) => v == header && k != key);
        if (header == null) {
          _mapping.remove(key);
        } else {
          _mapping[key] = header;
        }
      });

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref.read(importsRepositoryProvider).importFile(
            widget.file,
            marketplace: _marketplace!,
            storeName: _storeName.text.trim(),
            mapping: _mapping,
          );
      if (!mounted) return;
      await showIkDialogWith<void>(context: context, builder: (_, animation) => ImportResultDialog(result: result, animation: animation));
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'Impor gagal. Coba lagi.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final p = widget.preview;
    final missing = _missing;
    final fieldRows = [
      for (final f in p.fields)
        _FieldRow(
          field: f,
          headers: p.selectableHeaders,
          selected: _mapping[f.key],
          sample: _mapping[f.key] == null ? null : p.sampleOf(_mapping[f.key]!),
          onChanged: (h) => _setField(f.key, h),
        ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Periksa laporan')),
      body: ListView(
        padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
        children: [
          IkCard(
            child: Row(
              children: [
                const IkIconTile(icon: FLucideIcons.fileSpreadsheet, size: 40),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.fileName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary)),
                      Text('${p.rowCount} baris data', style: TextStyle(fontSize: 14, color: c.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _StepTitle(number: 1, title: 'Laporan ini dari toko mana?'),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final m in Marketplace.values)
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  avatar: Container(width: 10, height: 10, decoration: BoxDecoration(color: m.dotColor(c), shape: BoxShape.circle)),
                  // Titik warna sudah jadi penanda; centang bawaan tidak perlu.
                  showCheckmark: false,
                  label: Text(m.label, style: const TextStyle(fontSize: 14)),
                  selected: _marketplace == m,
                  onSelected: (_) => setState(() => _marketplace = m),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          FTextField(
            control: .managed(controller: _storeName),
            maxLength: 60,
            textInputAction: TextInputAction.done,
            label: const Text('Nama toko'),
            hint: 'mis. Tenun Mama Ria',
          ),
          const SizedBox(height: AppSpacing.xl),
          const _StepTitle(number: 2, title: 'Cocokkan kolom'),
          const SizedBox(height: AppSpacing.xxs),
          Padding(
            // Sejajar dengan judul langkah (setelah lingkaran nomor).
            padding: const EdgeInsets.only(left: _StepTitle.indent),
            child: Text('Contoh dari baris pertama.', style: TextStyle(fontSize: 14, color: c.textSecondary)),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (missing.isNotEmpty)
            _Notice(
              color: c.riskMedium,
              icon: FLucideIcons.circleAlert,
              text: 'Belum dipilih: ${missing.join(', ')}.',
            ),
          // Semua kolom wajib sudah dikenali → pemetaan cukup dibuka bila perlu.
          if (_startedComplete)
            IkExpander(label: 'Cek ${p.fields.length} kolom', child: Column(children: fieldRows))
          else ...[
            const IkSectionHeader('Cocokkan kolom'),
            ...fieldRows,
          ],
          if (p.personalColumns.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            _Notice(
              color: c.riskLow,
              icon: FLucideIcons.shieldCheck,
              text: 'Tidak disimpan: ${p.personalColumns.join(', ')}',
            ),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.xs),
            _Notice(color: c.riskHigh, icon: FLucideIcons.circleX, text: error),
          ],
          const SizedBox(height: AppSpacing.m),
          SizedBox(
            width: double.infinity,
            child: IkButton(
              onPressed: _canSubmit ? _submit : null,
              child: Text(_submitting ? 'Mengimpor...' : 'Impor ${p.rowCount} baris'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul langkah bernomor: nomor dalam lingkaran bertint + judul.
class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.number, required this.title});

  final int number;
  final String title;

  static const double _size = 28;

  /// Lebar lingkaran + jarak: dipakai teks keterangan di bawah judul.
  static const double indent = _size + AppSpacing.s;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Semantics(
      header: true,
      label: 'Langkah $number: $title',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.tint(c.primary), shape: BoxShape.circle),
            child: Text('$number', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.primary)),
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field, required this.headers, required this.selected, required this.sample, required this.onChanged});

  final ImportFieldInfo field;
  final List<String> headers;
  final String? selected;
  final String? sample;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final optional = !field.required && field.key != 'unitPrice' && field.key != 'total';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String?>(
            // Nilai ikut di key: bila kolom ini dipakai field lain, dropdown dibangun ulang.
            key: ValueKey('field-${field.key}-$selected'),
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(labelText: field.required ? '${field.label} *' : optional ? '${field.label} (opsional)' : field.label),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Tidak ada')),
              for (final h in headers) DropdownMenuItem<String?>(value: h, child: Text(h, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: onChanged,
          ),
          if (sample != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text('Contoh: $sample', style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.color, required this.icon, required this.text});

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.tint(color), borderRadius: BorderRadius.circular(AppRadius.s)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: c.textPrimary))),
        ],
      ),
    );
  }
}

/// Ringkasan hasil impor (angka dari backend).
class ImportResultDialog extends StatelessWidget {
  const ImportResultDialog({super.key, required this.result, this.animation});

  final ImportResult result;
  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final r = result;
    final lines = <String>[
      if (r.ordersAlreadyImported > 0) '${r.ordersAlreadyImported} pesanan sudah ada, dilewati.',
      if (r.rowsSkipped > 0 && r.errors.isNotEmpty) '${r.rowsSkipped} baris dilewati, misalnya:',
    ];
    final imported = r.ordersImported > 0;
    return IkDialog(
      animation: animation,
      // Ikon + judul (tidak hanya warna).
      icon: imported ? FLucideIcons.circleCheckBig : FLucideIcons.info,
      iconColor: imported ? c.riskLow : c.textSecondary,
      title: imported ? 'Laporan masuk' : 'Tidak ada data baru',
      body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.summary, style: const TextStyle(fontSize: 15)),
            for (final l in lines) ...[const SizedBox(height: 8), Text(l, style: const TextStyle(fontSize: 14))],
            for (final e in r.errors.take(3))
              Text('• Baris ${e.row}: ${e.message}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
            if (r.unmatchedProducts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Belum di katalog: ${r.unmatchedProducts.take(5).join(', ')}.', style: const TextStyle(fontSize: 14)),
            ],
            if (r.unknownStatuses.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Status tak dikenal (dianggap selesai): ${r.unknownStatuses.join(', ')}.', style: const TextStyle(fontSize: 14)),
            ],
          ],
        ),
      actions: [IkButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Oke'))],
    );
  }
}
