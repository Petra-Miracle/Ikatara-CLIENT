import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Satu baris menu "+": ikon garis + label. `null` di daftar = garis pemisah.
class PlusMenuItem {
  const PlusMenuItem({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Menu mengambang di atas kolom ketik, rata kiri dengan tombol "+"
/// (kartu membulat, ikon + label, pemisah antar-kelompok). Ditutup dengan
/// mengetuk di luar menu atau tombol kembali. Memilih item menutup menu dulu,
/// lalu menjalankan aksinya.
Future<void> showPlusMenu(BuildContext context, {required Rect anchor, required List<PlusMenuItem?> items}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup menu',
    barrierColor: Colors.transparent,
    transitionDuration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, _, _) {
      final size = MediaQuery.sizeOf(dialogContext);
      const gap = AppSpacing.xs;
      final left = anchor.left.clamp(AppSpacing.s, math.max(AppSpacing.s, size.width - 200)).toDouble();
      return Stack(
        children: [
          Positioned(
            left: left,
            bottom: size.height - anchor.top + gap,
            width: math.min(300, size.width - left - AppSpacing.s),
            child: _PlusMenuCard(
              items: items,
              maxHeight: math.max(120, anchor.top - gap - MediaQuery.paddingOf(dialogContext).top - AppSpacing.s),
            ),
          ),
        ],
      );
    },
    // Muncul dari arah tombol "+" (kiri bawah): pudar + sedikit membesar.
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          alignment: Alignment.bottomLeft,
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PlusMenuCard extends StatelessWidget {
  const _PlusMenuCard({required this.items, required this.maxHeight});

  final List<PlusMenuItem?> items;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final radius = BorderRadius.circular(AppRadius.xl - 8);
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Menu lainnya',
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: c.raisedShadow),
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: c.border)),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in items)
                    if (item == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.xxs),
                        child: Divider(height: 1, thickness: 1, color: c.border),
                      )
                    else
                      _PlusMenuRow(item: item),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlusMenuRow extends StatelessWidget {
  const _PlusMenuRow({required this.item});

  final PlusMenuItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        item.onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l, vertical: AppSpacing.xs),
          child: Row(
            children: [
              Icon(item.icon, size: 22, color: c.textPrimary),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: c.textPrimary, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
