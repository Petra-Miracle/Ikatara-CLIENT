import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../app/theme.dart';
import 'ik_ui.dart';

// Pola tata letak bersama supaya semua layar terlihat satu keluarga:
// satu informasi utama per baris, rincian dibuka hanya bila perlu.

/// Lebar isi maksimum: di tablet & HP mendatar baris teks tidak melar.
const double ikContentMaxWidth = 720;

/// Padding halaman: minimal 16 di sisi, isi di tengah pada layar lebar, dan
/// tidak tertutup poni atau bilah gestur.
EdgeInsets ikPagePadding(BuildContext context, {double top = 8, double bottom = 32, bool safeBottom = true}) {
  final safe = MediaQuery.paddingOf(context);
  final side = math.max(16.0, (MediaQuery.sizeOf(context).width - ikContentMaxWidth) / 2);
  return EdgeInsets.fromLTRB(
    math.max(side, safe.left + 16),
    top,
    math.max(side, safe.right + 16),
    bottom + (safeBottom ? safe.bottom : 0),
  );
}

/// Judul bagian + aksi kecil di kanan (mis. "Tambah").
class IkSectionHeader extends StatelessWidget {
  const IkSectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: trailing == null ? 0 : IkButton.minHeight),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textSecondary)),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Satu kartu berisi beberapa baris dengan garis pemisah tipis
/// (pengganti tumpukan kartu terpisah).
class IkGroup extends StatelessWidget {
  const IkGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: c.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 16, color: c.border),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Baris ringkas: ikon · judul + satu keterangan · nilai/aksi.
class IkRow extends StatelessWidget {
  const IkRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.titleMaxLines = 2,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  final String title;

  /// Teks atau widget satu baris (mis. titik marketplace + label).
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final int titleMaxLines;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: titleMaxLines,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.3, color: c.textPrimary),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    DefaultTextStyle.merge(
                      style: TextStyle(fontSize: 14, height: 1.35, color: c.textSecondary),
                      child: subtitle!,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              // Dibatasi (bukan Flexible, yang mengambil separuh baris) supaya
              // judul tetap lega, nilai rata kanan, dan teks besar turun baris.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: math.min(MediaQuery.sizeOf(context).width, ikContentMaxWidth) * 0.42),
                child: trailing!,
              ),
            ],
          ],
        ),
      ),
    );
    return onTap == null ? row : Semantics(button: true, child: InkWell(onTap: onTap, child: row));
  }
}

/// Ikon di lingkaran berlatar tipis.
class IkIconDot extends StatelessWidget {
  const IkIconDot({super.key, required this.icon, required this.color, this.size = 36});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: context.ikatara.tint(color), shape: BoxShape.circle),
    child: Icon(icon, size: size / 2, color: color),
  );
}

/// Rincian yang tertutup secara default: yang penting tampil dulu.
class IkExpander extends StatefulWidget {
  const IkExpander({super.key, required this.label, required this.child, this.openLabel = 'Tutup'});

  final String label;
  final String openLabel;
  final Widget child;

  @override
  State<IkExpander> createState() => _IkExpanderState();
}

class _IkExpanderState extends State<IkExpander> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_open) Padding(padding: const EdgeInsets.only(top: 8), child: widget.child),
      IkMoreButton(
        label: _open ? widget.openLabel : widget.label,
        open: _open,
        onTap: () => setState(() => _open = !_open),
      ),
    ],
  );
}

/// Tautan "… ⌄" selebar kartu (tinggi ≥48dp).
class IkMoreButton extends StatelessWidget {
  const IkMoreButton({super.key, required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.s),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: IkButton.minHeight),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.primary)),
              ),
              const SizedBox(width: 4),
              Icon(open ? FLucideIcons.chevronUp : FLucideIcons.chevronDown, size: 18, color: c.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daftar yang menampilkan [limit] baris dulu; sisanya lewat "Lihat N lainnya".
class IkLimitedList extends StatefulWidget {
  const IkLimitedList({super.key, required this.children, this.limit = 4});

  final List<Widget> children;
  final int limit;

  @override
  State<IkLimitedList> createState() => _IkLimitedListState();
}

class _IkLimitedListState extends State<IkLimitedList> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.children;
    final hidden = all.length - widget.limit;
    final shown = _open || hidden <= 0 ? all : all.take(widget.limit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...shown,
        if (hidden > 0)
          IkMoreButton(
            label: _open ? 'Sembunyikan' : 'Lihat $hidden lainnya',
            open: _open,
            onTap: () => setState(() => _open = !_open),
          ),
      ],
    );
  }
}

/// Pilihan 2–3 segmen selebar wadah (mis. Harian | Bulanan).
class IkSegmented<T> extends StatelessWidget {
  const IkSegmented({super.key, required this.options, required this.selected, required this.onSelect});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.m)),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                inMutuallyExclusiveGroup: true,
                selected: value == selected,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.s),
                    onTap: () => onSelect(value),
                    child: AnimatedContainer(
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
                      constraints: const BoxConstraints(minHeight: IkButton.minHeight),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        // Transparan supaya riak sentuhan di bawahnya terlihat.
                        color: value == selected ? c.surface : c.surface.withValues(alpha: 0),
                        borderRadius: BorderRadius.circular(AppRadius.s),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: value == selected ? FontWeight.w700 : FontWeight.w500,
                          color: value == selected ? c.textPrimary : c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Kerangka daftar saat memuat: bentuknya sama dengan hasil akhirnya supaya
/// isi tidak melompat. Denyutnya mati bila pengguna mengurangi animasi.
class IkListSkeleton extends StatefulWidget {
  const IkListSkeleton({super.key, this.rows = 4});

  final int rows;

  @override
  State<IkListSkeleton> createState() => _IkListSkeletonState();
}

class _IkListSkeletonState extends State<IkListSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.5,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: height,
        decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.s)),
      ),
    );
    return Semantics(
      label: 'Memuat',
      child: IkGroup(
        children: [
          for (var i = 0; i < widget.rows; i++)
            Padding(
              padding: const EdgeInsets.all(16),
              child: FadeTransition(
                opacity: _pulse,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [bar(i.isEven ? 0.7 : 0.55, 14), const SizedBox(height: 10), bar(0.4, 12)],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// [IkListSkeleton] sebagai isi satu halaman penuh.
class IkPageSkeleton extends StatelessWidget {
  const IkPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    padding: ikPagePadding(context),
    children: const [IkListSkeleton()],
  );
}
