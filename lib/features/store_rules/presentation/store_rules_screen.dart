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
import '../../../app/routes.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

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
      drawer: const AppDrawer(current: AppRoutes.storeRules),
      appBar: AppBar(leading: const IkMenuButton(), title: const Text('Aturan toko')),
      body: switch (overview) {
        AsyncData(:final value) => RefreshIndicator(
            onRefresh: () => ref.refresh(storeRulesProvider.future),
            child: ListView(
              padding: ikPagePadding(context, top: AppSpacing.xs, bottom: AppSpacing.xxl),
              children: [
                _AutonomySection(
                  selected: value.autonomy,
                  onSelect: (level) => _guard(context, () => controller.setAutonomy(level), done: 'Tingkat otonomi: ${level.label}'),
                ),
                const SizedBox(height: AppSpacing.xl),
                _RulesHeader(onAdd: () => _addRule(context, ref)),
                const SizedBox(height: AppSpacing.s),
                if (value.rules.isEmpty)
                  const EmptyState(
                    icon: FLucideIcons.shieldCheck,
                    title: 'Belum ada aturan',
                    subtitle: 'Contoh: harga minimum.',
                  )
                else
                  for (final rule in value.rules)
                    _RuleTile(
                      rule: rule,
                      onToggle: (active) => _guard(context, () => controller.setActive(rule, active)),
                      onEdit: () => _editRule(context, ref, rule),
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
        _ => const IkPageSkeleton(),
      },
    );
  }

  Future<void> _addRule(BuildContext context, WidgetRef ref) async {
    final type = await showIkSheet<RuleType>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.m, 0, AppSpacing.m, AppSpacing.m),
        children: [
          Text('Pilih jenis aturan', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          for (final t in RuleType.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: FTile(
                prefix: IkIconTile(icon: t.icon),
                title: Text(t.label),
                subtitle: Text(t.hint),
                suffix: const Icon(FLucideIcons.chevronRight),
                onPress: () => Navigator.of(context).pop(t),
              ),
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
    await _guard(context, () => ref.read(storeRulesProvider.notifier).add(type, params), done: 'Aturan disimpan dan langsung berlaku.');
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
        const _SectionTitle(icon: FLucideIcons.gauge, title: 'Tingkat otonomi'),
        const SizedBox(height: AppSpacing.s),
        // Pilihan berbentuk kartu: FRadio di dalam kartu yang seluruhnya bisa diketuk.
        for (final level in AutonomyLevel.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Semantics(
              inMutuallyExclusiveGroup: true,
              selected: level == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(level),
                child: IkCard(
                  borderColor: level == selected ? c.primary : null,
                  child: FRadio(
                    value: level == selected,
                    onChange: (_) => onSelect(level),
                    label: Text(level.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    description: Text(level.description, style: TextStyle(fontSize: 14, color: c.textSecondary)),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xxs),
        // Kotak bertint merah + ikon (tidak hanya warna), sama gayanya dengan
        // catatan "Terlambat" di Rencana produksi.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: AppSpacing.xs),
          decoration: BoxDecoration(color: c.tint(c.riskHigh), borderRadius: BorderRadius.circular(AppRadius.s)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(FLucideIcons.shieldAlert, size: 18, color: c.riskHigh),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Aksi berisiko tinggi selalu minta persetujuan + konfirmasi ganda.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary),
                ),
              ),
            ],
          ),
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
          const Expanded(child: _SectionTitle(icon: FLucideIcons.shieldCheck, title: 'Aturan yang wajib dipatuhi')),
          const SizedBox(width: AppSpacing.xs),
          IkButton(variant: IkButtonVariant.secondary, onPressed: onAdd, icon: FLucideIcons.plus, child: const Text('Tambah')),
        ],
      );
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
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: IkCard(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s, AppSpacing.xs, AppSpacing.xxs, AppSpacing.xs),
        child: Row(
          children: [
            // Ikon jenis aturan; abu-abu bila aturan tidak berlaku.
            IkIconTile(icon: rule.type.icon, color: rule.active ? c.primary : c.textSecondary, size: 36),
            const SizedBox(width: AppSpacing.s),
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
              child: SizedBox(
                width: IkButton.minHeight + 8,
                height: IkButton.minHeight,
                child: Center(child: FSwitch(value: rule.active, onChange: onToggle)),
              ),
            ),
            PopupMenuButton<void>(
              tooltip: 'Pilihan aturan',
              icon: Icon(FLucideIcons.ellipsisVertical, size: 20, color: c.textSecondary),
              itemBuilder: (_) => [
                PopupMenuItem(onTap: onEdit, child: const Text('Ubah aturan')),
                PopupMenuItem(onTap: onDelete, child: const Text('Hapus aturan')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Judul bagian: ikon dalam kotak + judul (sama dengan kepala kartu lain).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IkIconTile(icon: icon),
          const SizedBox(width: AppSpacing.s),
          Flexible(
            child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ),
        ],
      );
}

/// Ikon per jenis aturan (kartu aturan & sheet "Pilih jenis aturan").
extension RuleTypeIcon on RuleType {
  IconData get icon => switch (this) {
        RuleType.minPrice => FLucideIcons.tag,
        RuleType.maxPriceChangePct => FLucideIcons.percent,
        RuleType.autoAcceptOrderMaxQty => FLucideIcons.packageCheck,
        RuleType.quietHours => FLucideIcons.moon,
        RuleType.neverAuto => FLucideIcons.hand,
      };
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
            hint: 'mis. Tenun · kosong = semua produk',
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
            'Aktif di mode Seimbang / Percaya penuh.',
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
          Text('Waktu Indonesia Tengah (WITA).', style: TextStyle(fontSize: 14, color: context.ikatera.textSecondary)),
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
