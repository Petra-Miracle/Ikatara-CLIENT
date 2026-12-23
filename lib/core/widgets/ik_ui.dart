import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';

/// Komponen dasar Ikatera di atas Forui (AGENTS.md §11: UI kit utama Forui).
/// Semua layar memakai pembungkus ini, bukan widget Forui mentah, supaya
/// aturan Ikatera berlaku di satu tempat:
/// * target sentuh ≥48dp (tombol Forui varian touch hanya 44dp),
/// * teks ≥14sp, warna dari token tema,
/// * badge selalu ikon + label (tidak hanya warna).

enum IkButtonVariant { primary, secondary, outline, ghost, destructive }

/// Tombol berbasis [FButton].
class IkButton extends StatelessWidget {
  const IkButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.variant = IkButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.semanticsLabel,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final IkButtonVariant variant;
  final IconData? icon;

  /// Menampilkan indikator putar dan menonaktifkan tombol.
  final bool loading;
  final String? semanticsLabel;

  static const double minHeight = 48;

  FButtonVariant get _variant => switch (variant) {
    IkButtonVariant.primary => FButtonVariant.primary,
    IkButtonVariant.secondary => FButtonVariant.secondary,
    IkButtonVariant.outline => FButtonVariant.outline,
    IkButtonVariant.ghost => FButtonVariant.ghost,
    IkButtonVariant.destructive => FButtonVariant.destructive,
  };

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight, minWidth: minHeight),
      // Isi FButton diletakkan di Row tanpa Flexible, jadi teks panjang bisa
      // meluap. Child dibungkus Flexible supaya turun baris; IntrinsicWidth
      // memberi Row lebar terbatas juga saat induknya tidak membatasi (mis.
      // tombol di dalam Row), dan aman dipakai di dalam dialog Material.
      child: IntrinsicWidth(
        child: FButton(
          variant: _variant,
          onPress: loading ? null : onPressed,
          semanticsLabel: semanticsLabel,
          mainAxisSize: MainAxisSize.min,
          prefix: loading ? const FCircularProgress(size: .sm) : (icon == null ? null : Icon(icon)),
          child: Flexible(
            child: DefaultTextStyle.merge(style: const TextStyle(fontWeight: FontWeight.w600), child: child),
          ),
        ),
      ),
    );
  }
}

/// Badge kecil berbasis [FBadge]: ikon + label dengan warna depan [fg] di atas
/// latar tipis `tint(fg)`.
class IkBadge extends StatelessWidget {
  const IkBadge({super.key, required this.icon, required this.label, required this.fg, this.semantics, this.bold = false});

  final IconData icon;
  final String label;
  final Color fg;
  final String? semantics;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Semantics(
      label: semantics ?? label,
      excludeSemantics: true,
      child: FBadge(
        style: .delta(
          decoration: .value(
            BoxDecoration(color: c.tint(fg), borderRadius: BorderRadius.circular(AppRadius.pill)),
          ),
          labelTextStyle: .value(
            TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              height: 1.3,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: fg,
            ),
          ),
          padding: .value(const EdgeInsets.symmetric(horizontal: 10, vertical: 5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

/// Kartu berbasis [FCard] dengan padding Ikatera. [borderColor] dipakai untuk
/// kartu bertema risiko (garis tepi 1,5). Kartu biasa diberi bayangan halus
/// (`cardShadow`) supaya terpisah dari latar tanpa garis tepi yang tebal.
class IkCard extends StatelessWidget {
  const IkCard({super.key, required this.child, this.borderColor, this.padding = const EdgeInsets.all(AppSpacing.m)});

  final Widget child;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return FCard(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadius.m),
            border: Border.all(color: borderColor ?? c.border, width: borderColor == null ? 1 : 1.5),
            boxShadow: c.cardShadow,
          ),
        ),
      ),
      // Kartu selalu selebar wadahnya (seperti kartu data di chat & daftar).
      child: SizedBox(width: double.infinity, child: Padding(padding: padding, child: child)),
    );
  }
}

/// Ikon kecil di dalam kotak berwarna tipis — penanda judul kartu & baris
/// menu. [color] default = warna utama.
class IkIconTile extends StatelessWidget {
  const IkIconTile({super.key, required this.icon, this.color, this.size = 32});

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final fg = color ?? c.primary;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.tint(fg), borderRadius: BorderRadius.circular(AppRadius.s)),
        child: Icon(icon, size: size * 0.55, color: fg),
      ),
    );
  }
}

/// Tombol ☰ di kiri atas: membuka drawer milik [Scaffold] terdekat.
/// Dipakai di chat dan semua layar menu (menggantikan panah kembali).
/// Tetap IconButton Material (48dp) seperti AppBar lainnya.
class IkMenuButton extends StatelessWidget {
  const IkMenuButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Buka menu',
    icon: const Icon(FLucideIcons.menu),
    onPressed: () => Scaffold.of(context).openDrawer(),
  );
}

/// Indikator memuat berbasis [FCircularProgress].
class IkProgress extends StatelessWidget {
  const IkProgress({super.key, this.semanticsLabel = 'Memuat'});

  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => FCircularProgress(size: .lg, semanticsLabel: semanticsLabel);
}

/// Notifikasi singkat (toast Forui). Butuh `FToaster` di atasnya, yang
/// dipasang oleh `ikateraAppBuilder`.
void showIkToast(BuildContext context, String message, {bool error = false}) {
  showFToast(
    context: context,
    variant: error ? FToastVariant.destructive : FToastVariant.primary,
    title: Text(message),
    duration: const Duration(seconds: 4),
  );
}

/// Isi dialog berbasis [FDialog]: ikon (opsional), judul, isi, dan tombol aksi.
/// Dipakai lewat [showIkDialog] atau [showIkDialogWith] (untuk dialog ber-state).
class IkDialog extends StatelessWidget {
  const IkDialog({
    super.key,
    required this.animation,
    required this.title,
    required this.body,
    required this.actions,
    this.icon,
    this.iconColor,
  });

  final Animation<double>? animation;
  final String title;
  final Widget body;
  final List<Widget> actions;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return FDialog(
      animation: animation,
      semanticsLabel: title,
      builder: (context, style) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[Icon(icon, size: 32, color: iconColor ?? c.primary), const SizedBox(height: 12)],
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: body)),
            const SizedBox(height: 16),
            Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
      ),
    );
  }
}

/// Menampilkan dialog Forui yang isinya dibangun sendiri (mis. dialog ber-state
/// yang mengembalikan [IkDialog]).
Future<T?> showIkDialogWith<T>({
  required BuildContext context,
  required Widget Function(BuildContext context, Animation<double> animation) builder,
  bool barrierDismissible = true,
}) => showFDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (context, style, animation) => builder(context, animation),
);

/// Dialog sederhana: judul, isi, tombol aksi.
Future<T?> showIkDialog<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  required List<Widget> Function(BuildContext dialogContext) actions,
  IconData? icon,
  Color? iconColor,
  bool barrierDismissible = true,
}) => showIkDialogWith<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (context, animation) => IkDialog(
    animation: animation,
    title: title,
    body: body,
    actions: actions(context),
    icon: icon,
    iconColor: iconColor,
  ),
);

/// Sheet bawah berbasis `showFSheet` dengan latar kartu & sudut atas membulat.
Future<T?> showIkSheet<T>({required BuildContext context, required WidgetBuilder builder}) => showFSheet<T>(
  context: context,
  side: .btt,
  builder: (context) {
    final c = context.ikatera;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.l)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pegangan sheet (dekoratif; sheet ditutup dengan geser/ketuk luar).
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 10),
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(AppRadius.pill)),
              ),
            ),
            Flexible(child: builder(context)),
          ],
        ),
      ),
    );
  },
);
