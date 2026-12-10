import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme.dart';
import '../../../core/marketplace.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/data_badges.dart';
import '../../../core/widgets/state_views.dart';
import '../../chat/application/chat_controller.dart';
import '../data/listing_drafts_repository.dart';

/// Cek & pasang draf produk (Alur 3 langkah 4): penjual mengedit draf buatan
/// agen, mengisi harga + stok, memilih marketplace, lalu "Pasang". Pemasangan
/// hanya berupa USULAN risiko tinggi → kartu persetujuan + konfirmasi ganda di chat.
/// Mengembalikan `true` bila usulan sudah dibuat.
class ListingDraftScreen extends ConsumerStatefulWidget {
  const ListingDraftScreen({super.key, required this.draftId});

  final String draftId;

  @override
  ConsumerState<ListingDraftScreen> createState() => _ListingDraftScreenState();
}

class _ListingDraftScreenState extends ConsumerState<ListingDraftScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _marketplaces = <Marketplace>{};

  ListingDraft? _draft;
  Object? _loadError;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description, _price, _stock]) {
      c.addListener(() => setState(() {}));
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _price, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final d = await ref.read(listingDraftsRepositoryProvider).get(widget.draftId);
      if (!mounted) return;
      setState(() {
        _draft = d;
        _title.text = d.title;
        _description.text = d.description;
        _price.text = d.price?.toString() ?? '';
        _stock.text = d.initialStock?.toString() ?? '';
        _marketplaces
          ..clear()
          ..addAll(d.targetMarketplaces);
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  int? get _priceValue => int.tryParse(_price.text);
  int? get _stockValue => int.tryParse(_stock.text);

  /// Kalimat yang menjelaskan kenapa belum bisa dipasang (null = siap).
  String? get _missing {
    if (_title.text.trim().length < 5) return 'Judul minimal 5 huruf.';
    if (_description.text.trim().length < 20) return 'Deskripsi minimal 20 huruf.';
    if ((_priceValue ?? 0) <= 0) return 'Isi harga jual.';
    if (_stockValue == null) return 'Isi stok awal.';
    if (_marketplaces.isEmpty) return 'Pilih minimal satu marketplace.';
    return null;
  }

  ListingDraftPatch get _patch => ListingDraftPatch(
        title: _title.text.trim(),
        description: _description.text.trim(),
        price: _priceValue,
        initialStock: _stockValue,
        targetMarketplaces: [for (final m in Marketplace.values) if (_marketplaces.contains(m)) m],
      );

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : 'Belum berhasil. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run(() async {
        if (_title.text.trim().length < 5 || _description.text.trim().length < 20) {
          throw const ApiException(code: 'VALIDATION_ERROR', message: 'Judul minimal 5 huruf dan deskripsi minimal 20 huruf.');
        }
        final d = await ref.read(listingDraftsRepositoryProvider).update(widget.draftId, _patch);
        if (!mounted) return;
        setState(() => _draft = d);
        _toast('Draf disimpan.');
      });

  Future<void> _publish() => _run(() async {
        await ref.read(listingDraftsRepositoryProvider).update(widget.draftId, _patch);
        await ref.read(chatControllerProvider.notifier).publishDraft(widget.draftId, _patch.targetMarketplaces);
        if (mounted) Navigator.of(context).pop(true);
      });

  Future<void> _discard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buang draf ini?'),
        content: const Text('Draf tidak bisa dipakai lagi. Tidak ada yang berubah di marketplace.', style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Buang')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await ref.read(listingDraftsRepositoryProvider).discard(widget.draftId);
      if (!mounted) return;
      _toast('Draf dibuang.');
      Navigator.of(context).pop(false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Scaffold(
      appBar: AppBar(title: const Text('Draf produk')),
      body: switch ((draft, _loadError)) {
        (_, final error?) => ErrorState(
            title: 'Draf belum bisa dimuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: _load,
          ),
        (null, _) => const Center(child: CircularProgressIndicator()),
        (final d?, _) => _form(d),
      },
    );
  }

  Widget _form(ListingDraft d) {
    final c = context.ikatera;
    final missing = _missing;
    final readOnly = !d.editable || _busy;
    final range = (d.priceMin, d.priceMax);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Wrap(spacing: 8, runSpacing: 6, children: [
          if (d.aiGenerated) const AiContentBadge(),
          if (d.isSimulated) const SimulationBadge(),
        ]),
        if (!d.editable) ...[
          const SizedBox(height: 12),
          _Notice(
            color: c.riskLow,
            icon: LucideIcons.circleCheckBig,
            text: d.status == ListingDraftStatus.published ? 'Draf ini sudah dipasang ke marketplace.' : 'Draf ini sudah dibuang.',
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          readOnly: readOnly,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Judul produk'),
        ),
        TextField(
          controller: _description,
          readOnly: readOnly,
          minLines: 4,
          maxLines: 10,
          maxLength: 2000,
          decoration: const InputDecoration(
            labelText: 'Deskripsi',
            helperText: 'Periksa lagi: pastikan bahan dan ukurannya benar.',
          ),
        ),
        const SizedBox(height: 8),
        Text('Kategori: ${d.category}', style: TextStyle(fontSize: 14, color: c.textSecondary)),
        const SizedBox(height: 16),
        TextField(
          controller: _price,
          readOnly: readOnly,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          decoration: InputDecoration(
            labelText: 'Harga jual (Rp)',
            helperText: switch (range) {
              (final min?, final max?) => 'Saran ${formatRupiah(min)}–${formatRupiah(max)}${d.trendSource == null ? '' : ' (${d.trendSource})'}',
              _ => 'Belum ada data harga; isi sesuai hitunganmu.',
            },
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _stock,
          readOnly: readOnly,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          decoration: const InputDecoration(labelText: 'Stok awal', helperText: 'Jumlah barang yang sudah siap dijual.'),
        ),
        const SizedBox(height: 20),
        Text('Pasang di marketplace mana?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in Marketplace.values)
              FilterChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                avatar: Container(width: 10, height: 10, decoration: BoxDecoration(color: m.dotColor(c), shape: BoxShape.circle)),
                label: Text(m.label, style: const TextStyle(fontSize: 14)),
                selected: _marketplaces.contains(m),
                onSelected: readOnly ? null : (on) => setState(() => on ? _marketplaces.add(m) : _marketplaces.remove(m)),
              ),
          ],
        ),
        if (_error case final error?) ...[
          const SizedBox(height: 12),
          _Notice(color: c.riskHigh, icon: LucideIcons.circleX, text: error),
        ],
        if (d.editable) ...[
          const SizedBox(height: 20),
          if (missing != null) Text(missing, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: missing == null && !_busy ? _publish : null,
              icon: const Icon(LucideIcons.store),
              label: Text(_busy ? 'Memproses...' : 'Pasang ke marketplace'),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Belum langsung tampil: kamu akan diminta menyetujui dan mengonfirmasi dulu di chat.',
            style: TextStyle(fontSize: 14, color: c.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: _busy ? null : _save, child: const Text('Simpan draf'))),
              const SizedBox(width: 8),
              Expanded(child: TextButton(onPressed: _busy ? null : _discard, child: const Text('Buang draf'))),
            ],
          ),
        ],
      ],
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
    final c = context.ikatera;
    return Container(
      width: double.infinity,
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
