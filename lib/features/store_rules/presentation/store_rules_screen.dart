import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json.dart';
import '../../../core/widgets/state_views.dart';
import '../application/store_rules_controller.dart';
import '../data/rules_repository.dart';

/// Aturan toko & tingkat otonomi (AGENTS.md Alur 7). Hanya penjual yang bisa
/// mengubahnya; agen hanya mematuhi.
class StoreRulesScreen extends ConsumerWidget {
  const StoreRulesScreen({super.key});

  static void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  static Future<void> _guard(BuildContext context, Future<void> Function() action, {String? done}) async {
    try {
      await action();
      if (done != null && context.mounted) _toast(context, done);
    } on ApiException catch (e) {
      if (context.mounted) _toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(storeRulesProvider);
    final controller = ref.read(storeRulesProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Aturan toko')),
      body: switch (overview) {
        AsyncData(:final value) => RefreshIndicator(
            onRefresh: () => ref.refresh(storeRulesProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _AutonomySection(
                  selected: value.autonomy,
                  onSelect: (level) => _guard(context, () => controller.setAutonomy(level), done: 'Tingkat otonomi: ${level.label}'),
                ),
                const SizedBox(height: 24),
                _RulesHeader(onAdd: () => _addRule(context, ref)),
                const SizedBox(height: 8),
                if (value.rules.isEmpty)
                  const EmptyState(
                    icon: LucideIcons.shieldCheck,
                    title: 'Belum ada aturan',
                    subtitle: 'Tambahkan batasan, misalnya harga minimum, supaya agen tidak melewatinya.',
                  )
                else
                  for (final rule in value.rules)
                    _RuleTile(
                      rule: rule,
                      onToggle: (active) => _guard(context, () => controller.setActive(rule, active)),
                      onDelete: () => _confirmDelete(context, ref, rule),
                    ),
              ],
            ),
          ),
        AsyncError(:final error) => ErrorState(
            title: 'Aturan toko belum bisa dimuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: () => ref.invalidate(storeRulesProvider),
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Future<void> _addRule(BuildContext context, WidgetRef ref) async {
    final type = await showModalBottomSheet<RuleType>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final t in RuleType.values)
              ListTile(
                title: Text(t.label),
                subtitle: Text(t.hint, style: const TextStyle(fontSize: 14)),
                onTap: () => Navigator.of(context).pop(t),
              ),
          ],
        ),
      ),
    );
    if (type == null || !context.mounted) return;
    final params = await showDialog<Json>(context: context, builder: (_) => RuleFormDialog(type: type));
    if (params == null || !context.mounted) return;
    await _guard(context, () => ref.read(storeRulesProvider.notifier).add(type, params), done: 'Aturan disimpan dan langsung berlaku.');
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, StoreRule rule) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus aturan ini?'),
        content: Text(rule.description),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await _guard(context, () => ref.read(storeRulesProvider.notifier).remove(rule), done: 'Aturan dihapus.');
  }
}

class _AutonomySection extends StatelessWidget {
  const _AutonomySection({required this.selected, required this.onSelect});

  final AutonomyLevel selected;
  final ValueChanged<AutonomyLevel> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Seberapa bebas Ikatera bertindak?', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final level in AutonomyLevel.values)
          Semantics(
            inMutuallyExclusiveGroup: true,
            selected: level == selected,
            child: Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.m),
                side: BorderSide(color: level == selected ? c.primary : c.border, width: level == selected ? 2 : 1),
              ),
              child: ListTile(
                minVerticalPadding: 12,
                leading: Icon(level == selected ? LucideIcons.circleCheck : LucideIcons.circle, color: level == selected ? c.primary : c.textSecondary),
                title: Text(level.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(level.description, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                onTap: () => onSelect(level),
              ),
            ),
          ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.shieldAlert, size: 18, color: c.riskHigh),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Aksi berisiko tinggi (ubah harga, tolak pesanan, pasang produk) selalu minta persetujuan + konfirmasi ganda.',
                style: TextStyle(fontSize: 14, color: c.textPrimary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RulesHeader extends StatelessWidget {
  const _RulesHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text('Aturan yang wajib dipatuhi', style: Theme.of(context).textTheme.titleMedium)),
          FilledButton.tonalIcon(onPressed: onAdd, icon: const Icon(LucideIcons.plus), label: const Text('Tambah')),
        ],
      );
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.rule, required this.onToggle, required this.onDelete});

  final StoreRule rule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final pendingProposal = rule.proposedByAgent && !rule.approved;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(rule.description, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    pendingProposal
                        ? 'Usulan agen · aktifkan untuk menyetujui'
                        : rule.active
                            ? rule.type.label
                            : '${rule.type.label} · nonaktif',
                    style: TextStyle(fontSize: 14, color: pendingProposal ? c.accentText : c.textSecondary),
                  ),
                ],
              ),
            ),
            Semantics(
              label: rule.description,
              child: Switch(value: rule.active, onChanged: onToggle),
            ),
            IconButton(tooltip: 'Hapus aturan', onPressed: onDelete, icon: const Icon(LucideIcons.trash2)),
          ],
        ),
      ),
    );
  }
}

/// Form per template aturan. Mengembalikan `params` sesuai docs/api.md, null = batal.
class RuleFormDialog extends StatefulWidget {
  const RuleFormDialog({super.key, required this.type});

  final RuleType type;

  @override
  State<RuleFormDialog> createState() => _RuleFormDialogState();
}

class _RuleFormDialogState extends State<RuleFormDialog> {
  final _category = TextEditingController();
  final _number = TextEditingController();
  int _qty = 2;
  TimeOfDay _start = const TimeOfDay(hour: 21, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 6, minute: 0);
  final _tools = <String>{'accept_order'};

  @override
  void dispose() {
    _category.dispose();
    _number.dispose();
    super.dispose();
  }

  int? get _numberValue => int.tryParse(_number.text);

  static String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// null = isian belum valid.
  Json? get _params => switch (widget.type) {
        RuleType.minPrice => (_numberValue ?? 0) >= 1
            ? {'minPrice': _numberValue, if (_category.text.trim().isNotEmpty) 'category': _category.text.trim()}
            : null,
        RuleType.maxPriceChangePct => switch (_numberValue) { final v? when v >= 1 && v <= 100 => {'maxPct': v}, _ => null },
        RuleType.autoAcceptOrderMaxQty => {'maxQty': _qty},
        RuleType.quietHours => _start == _end ? null : {'start': _hhmm(_start), 'end': _hhmm(_end), 'timezone': 'Asia/Makassar'},
        RuleType.neverAuto => _tools.isEmpty ? null : {'toolNames': _tools.toList()},
      };

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final params = _params;
    return AlertDialog(
      title: Text(widget.type.label),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.type.hint, style: TextStyle(fontSize: 14, color: c.textSecondary)),
            const SizedBox(height: 12),
            ..._fields(),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        FilledButton(onPressed: params == null ? null : () => Navigator.of(context).pop(params), child: const Text('Simpan')),
      ],
    );
  }

  List<Widget> _fields() {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    switch (widget.type) {
      case RuleType.minPrice:
        return [
          TextField(
            controller: _category,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Kategori (opsional)', hintText: 'mis. Tenun · kosong = semua produk'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _number,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(labelText: 'Harga minimum', prefixText: 'Rp'),
          ),
        ];
      case RuleType.maxPriceChangePct:
        return [
          TextField(
            controller: _number,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            decoration: const InputDecoration(labelText: 'Perubahan maksimal (1–100)', suffixText: '%'),
          ),
        ];
      case RuleType.autoAcceptOrderMaxQty:
        return [
          Text('Pesanan sampai berapa barang?', style: TextStyle(fontSize: 14, color: context.ikatera.textPrimary)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(tooltip: 'Kurangi', onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(LucideIcons.minus)),
              SizedBox(
                width: 72,
                child: Semantics(
                  liveRegion: true,
                  label: '$_qty barang',
                  child: ExcludeSemantics(child: Text('$_qty', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)),
                ),
              ),
              IconButton.outlined(tooltip: 'Tambah', onPressed: _qty < 100 ? () => setState(() => _qty++) : null, icon: const Icon(LucideIcons.plus)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Berlaku bila tingkat otonomi Seimbang atau Percaya penuh. Pertanyaan stok tetap muncul dulu.',
            style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary),
          ),
        ];
      case RuleType.quietHours:
        return [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mulai'),
            trailing: Text(_hhmm(_start), style: const TextStyle(fontSize: 16)),
            onTap: () => _pickTime(true),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Selesai'),
            trailing: Text(_hhmm(_end), style: const TextStyle(fontSize: 16)),
            onTap: () => _pickTime(false),
          ),
          Text('Waktu Indonesia Tengah (WITA).', style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary)),
        ];
      case RuleType.neverAuto:
        return [
          for (final entry in neverAutoTools.entries)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _tools.contains(entry.key),
              title: Text(entry.value),
              onChanged: (v) => setState(() => v == true ? _tools.add(entry.key) : _tools.remove(entry.key)),
            ),
        ];
    }
  }
}
