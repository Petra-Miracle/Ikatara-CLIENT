import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json.dart';
import '../../../core/widgets/ik_layout.dart';
import '../../../core/widgets/state_views.dart';
import '../application/store_rules_controller.dart';
import '../data/rules_repository.dart';
import '../../../core/widgets/ik_ui.dart';

/// Aturan toko & tingkat otonomi (AGENTS.md Alur 7). Hanya penjual yang bisa
/// mengubahnya; agen hanya mematuhi.
class StoreRulesScreen extends ConsumerWidget {
  const StoreRulesScreen({super.key});

  static void _toast(BuildContext context, String text) => showIkToast(context, text);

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
                  onSelect: (level) => _guard(context, () => controller.setAutonomy(level), done: 'Sekarang: ${level.label}'),
                ),
                const SizedBox(height: 24),
                IkSectionHeader(
                  'Aturan',
                  trailing: IkButton(
                    variant: IkButtonVariant.ghost,
                    onPressed: () => _addRule(context, ref),
                    icon: FLucideIcons.plus,
                    child: const Text('Tambah'),
                  ),
                ),
                if (value.rules.isEmpty)
                  const EmptyState(
                    icon: FLucideIcons.shieldCheck,
                    title: 'Belum ada aturan',
                  )
                else
                  IkGroup(
                    children: [
                      for (final rule in value.rules)
                        _RuleTile(
                          rule: rule,
                          onToggle: (active) => _guard(context, () => controller.setActive(rule, active)),
                          onEdit: () => _editRule(context, ref, rule),
                          onDelete: () => _confirmDelete(context, ref, rule),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        AsyncError(:final error) => ErrorState(
            title: 'Gagal memuat',
            subtitle: error is ApiException ? error.message : 'Coba lagi sebentar lagi.',
            onRetry: () => ref.invalidate(storeRulesProvider),
          ),
        _ => const Center(child: IkProgress()),
      },
    );
  }

  Future<void> _addRule(BuildContext context, WidgetRef ref) async {
    final type = await showIkSheet<RuleType>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text('Pilih jenis aturan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          IkGroup(
            children: [
              for (final t in RuleType.values)
                IkRow(
                  leading: Icon(_ruleIcon(t), size: 20, color: context.ikatera.textSecondary),
                  title: t.label,
                  onTap: () => Navigator.of(context).pop(t),
                ),
            ],
          ),
        ],
      ),
    );
    if (type == null || !context.mounted) return;
    final params = await showIkDialogWith<Json>(
      context: context,
      builder: (_, animation) => RuleFormDialog(type: type, animation: animation),
    );
    if (params == null || !context.mounted) return;
    await _guard(context, () => ref.read(storeRulesProvider.notifier).add(type, params), done: 'Aturan aktif.');
  }

  Future<void> _editRule(BuildContext context, WidgetRef ref, StoreRule rule) async {
    final params = await showIkDialogWith<Json>(
      context: context,
      builder: (_, animation) => RuleFormDialog(type: rule.type, initial: rule.params, animation: animation),
    );
    if (params == null || !context.mounted) return;
    await _guard(context, () => ref.read(storeRulesProvider.notifier).edit(rule, params), done: 'Aturan diubah.');
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, StoreRule rule) async {
    final ok = await showIkDialog<bool>(
      context: context,
      title: 'Hapus aturan ini?',
      body: Text(rule.description),
      actions: (dialog) => [
        IkButton(variant: IkButtonVariant.ghost, onPressed: () => Navigator.of(dialog).pop(false), child: const Text('Batal')),
        IkButton(variant: IkButtonVariant.destructive, onPressed: () => Navigator.of(dialog).pop(true), child: const Text('Hapus')),
      ],
    );
    if (ok != true || !context.mounted) return;
    await _guard(context, () => ref.read(storeRulesProvider.notifier).remove(rule), done: 'Aturan dihapus.');
  }
}

IconData _ruleIcon(RuleType t) => switch (t) {
  RuleType.minPrice => FLucideIcons.tag,
  RuleType.maxPriceChangePct => FLucideIcons.percent,
  RuleType.autoAcceptOrderMaxQty => FLucideIcons.circleCheckBig,
  RuleType.quietHours => FLucideIcons.moon,
  RuleType.neverAuto => FLucideIcons.hand,
};

/// Seberapa banyak yang boleh dikerjakan agen. Penjelasan hanya untuk pilihan
/// yang aktif supaya layar tidak penuh teks.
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
        const IkSectionHeader('Cara kerja Ikatera'),
        IkGroup(
          children: [
            for (final level in AutonomyLevel.values)
              Semantics(
                inMutuallyExclusiveGroup: true,
                selected: level == selected,
                child: IkRow(
                  onTap: () => onSelect(level),
                  title: level.label,
                  subtitle: level == selected ? Text(level.description) : null,
                  trailing: Icon(
                    level == selected ? FLucideIcons.circleCheckBig : FLucideIcons.circle,
                    size: 22,
                    color: level == selected ? c.primary : c.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(FLucideIcons.shieldAlert, size: 16, color: c.riskHigh),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Aksi berisiko selalu konfirmasi ganda', style: TextStyle(fontSize: 14, color: c.textSecondary)),
            ),
          ],
        ),
      ],
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.rule, required this.onToggle, required this.onEdit, required this.onDelete});

  final StoreRule rule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final pendingProposal = rule.proposedByAgent && !rule.approved;
    return IkRow(
      padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
      leading: Icon(_ruleIcon(rule.type), size: 20, color: rule.active ? c.primary : c.textSecondary),
      title: rule.description,
      titleMaxLines: 4,
      subtitle: pendingProposal ? Text('Usulan Ikatera', style: TextStyle(color: c.accentText)) : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: rule.description,
            child: SizedBox(
              width: IkButton.minHeight + 4,
              height: IkButton.minHeight,
              child: Center(child: FSwitch(value: rule.active, onChange: onToggle)),
            ),
          ),
          PopupMenuButton<void>(
            tooltip: 'Pilihan aturan',
            icon: Icon(FLucideIcons.ellipsisVertical, size: 18, color: c.textSecondary),
            itemBuilder: (_) => [
              PopupMenuItem(onTap: onEdit, child: const Text('Ubah aturan')),
              PopupMenuItem(onTap: onDelete, child: const Text('Hapus aturan')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Form per template aturan. Mengembalikan `params` sesuai docs/api.md, null = batal.
class RuleFormDialog extends StatefulWidget {
  const RuleFormDialog({super.key, required this.type, this.initial, this.animation});

  final RuleType type;

  /// Isi aturan yang sedang diubah; null = aturan baru.
  final Json? initial;

  /// Animasi masuk/keluar dari `showIkDialogWith`.
  final Animation<double>? animation;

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
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p == null) return;
    _category.text = readString(p, 'category') ?? '';
    _number.text = '${readInt(p, 'minPrice') ?? readInt(p, 'maxPct') ?? ''}';
    _qty = readInt(p, 'maxQty') ?? _qty;
    _start = _parse(readString(p, 'start')) ?? _start;
    _end = _parse(readString(p, 'end')) ?? _end;
    if (widget.type == RuleType.neverAuto) {
      _tools
        ..clear()
        ..addAll(readStrings(p, 'toolNames').where(neverAutoTools.containsKey));
    }
  }

  static TimeOfDay? _parse(String? hhmm) {
    final parts = hhmm?.split(':').map(int.tryParse).toList();
    return parts != null && parts.length == 2 && parts[0] != null && parts[1] != null
        ? TimeOfDay(hour: parts[0]!, minute: parts[1]!)
        : null;
  }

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
    return IkDialog(
      animation: widget.animation,
      title: widget.type.label,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.type.hint, style: TextStyle(fontSize: 14, color: c.textSecondary)),
          const SizedBox(height: 12),
          ..._fields(),
        ],
      ),
      actions: [
        IkButton(variant: IkButtonVariant.ghost, onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        IkButton(onPressed: params == null ? null : () => Navigator.of(context).pop(params), child: const Text('Simpan')),
      ],
    );
  }

  List<Widget> _fields() {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    switch (widget.type) {
      case RuleType.minPrice:
        return [
          FTextField(
            control: .managed(controller: _category, onChange: (_) => setState(() {})),
            label: const Text('Kategori (opsional)'),
            hint: 'Semua produk',
          ),
          const SizedBox(height: 12),
          FTextField(
            control: .managed(controller: _number, onChange: (_) => setState(() {})),
            label: const Text('Harga minimum'),
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            prefixBuilder: (context, style, variants) =>
                const Padding(padding: EdgeInsetsDirectional.only(start: 12, end: 4), child: Text('Rp')),
          ),
        ];
      case RuleType.maxPriceChangePct:
        return [
          FTextField(
            control: .managed(controller: _number, onChange: (_) => setState(() {})),
            label: const Text('Perubahan maksimal (1–100)'),
            keyboardType: TextInputType.number,
            inputFormatters: digits,
            suffixBuilder: (context, style, variants) =>
                const Padding(padding: EdgeInsetsDirectional.only(start: 4, end: 12), child: Text('%')),
          ),
        ];
      case RuleType.autoAcceptOrderMaxQty:
        return [
          Text('Pesanan sampai berapa barang?', style: TextStyle(fontSize: 14, color: context.ikatera.textPrimary)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(tooltip: 'Kurangi', onPressed: _qty > 1 ? () => setState(() => _qty--) : null, icon: const Icon(FLucideIcons.minus)),
              SizedBox(
                width: 72,
                child: Semantics(
                  liveRegion: true,
                  label: '$_qty barang',
                  child: ExcludeSemantics(child: Text('$_qty', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall)),
                ),
              ),
              IconButton.outlined(tooltip: 'Tambah', onPressed: _qty < 100 ? () => setState(() => _qty++) : null, icon: const Icon(FLucideIcons.plus)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tidak berlaku di mode Selalu tanya.',
            style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary),
          ),
        ];
      case RuleType.quietHours:
        return [
          FTile(
            title: const Text('Mulai'),
            suffix: Text(_hhmm(_start), style: const TextStyle(fontSize: 16)),
            onPress: () => _pickTime(true),
          ),
          const SizedBox(height: 8),
          FTile(
            title: const Text('Selesai'),
            suffix: Text(_hhmm(_end), style: const TextStyle(fontSize: 16)),
            onPress: () => _pickTime(false),
          ),
          const SizedBox(height: 8),
          Text('Waktu WITA', style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary)),
        ];
      case RuleType.neverAuto:
        return [
          for (final entry in neverAutoTools.entries)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: IkButton.minHeight),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FCheckbox(
                  value: _tools.contains(entry.key),
                  label: Text(entry.value),
                  onChange: (v) => setState(() => v ? _tools.add(entry.key) : _tools.remove(entry.key)),
                ),
              ),
            ),
        ];
    }
  }
}
