import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/ik_ui.dart';
import '../../chat/data/chat_models.dart';

/// Tombol "Ubah" pada kartu persetujuan. Mengembalikan angka yang berubah
/// (`key` dari server → nilai baru), null = batal.
Future<Map<String, int>?> showApprovalEditDialog(BuildContext context, ApprovalCardData card) =>
    showIkDialogWith<Map<String, int>>(
      context: context,
      builder: (_, animation) => _ApprovalEditDialog(card: card, animation: animation),
    );

class _ApprovalEditDialog extends StatefulWidget {
  const _ApprovalEditDialog({required this.card, required this.animation});

  final ApprovalCardData card;
  final Animation<double> animation;

  @override
  State<_ApprovalEditDialog> createState() => _ApprovalEditDialogState();
}

class _ApprovalEditDialogState extends State<_ApprovalEditDialog> {
  late final _controllers = {
    for (final f in widget.card.editable) f.key: TextEditingController(text: '${f.value}'),
  };

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _value(EditableField f) => int.tryParse(_controllers[f.key]!.text);

  static String _show(EditableField f, int n) => f.isRupiah ? formatRupiah(n) : '$n';

  /// Batas dari server; null = isian benar.
  String? _error(EditableField f) {
    final v = _value(f);
    if (v == null) return 'Isi angkanya.';
    if (v < f.min) return 'Minimal ${_show(f, f.min)}.';
    if (v > f.max) return 'Maksimal ${_show(f, f.max)}.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final fields = widget.card.editable;
    final valid = fields.every((f) => _error(f) == null);
    final changed = {
      for (final f in fields)
        if (_value(f) case final v? when v != f.value) f.key: v,
    };
    return IkDialog(
      animation: widget.animation,
      title: 'Ubah usulan',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in fields) ...[
            FTextField(
              control: .managed(controller: _controllers[f.key], onChange: (_) => setState(() {})),
              label: Text(f.label),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              prefixBuilder: f.isRupiah
                  ? (context, style, variants) =>
                      const Padding(padding: EdgeInsetsDirectional.only(start: 12, end: 4), child: Text('Rp'))
                  : null,
            ),
            if (_error(f) case final message?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(message, style: TextStyle(fontSize: 14, color: c.riskHigh)),
              ),
            const SizedBox(height: 12),
          ],
          Text('Tetap menunggu persetujuanmu', style: TextStyle(fontSize: 14, color: c.textSecondary)),
        ],
      ),
      actions: [
        IkButton(variant: IkButtonVariant.ghost, onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
        IkButton(
          onPressed: valid && changed.isNotEmpty ? () => Navigator.of(context).pop(changed) : null,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
