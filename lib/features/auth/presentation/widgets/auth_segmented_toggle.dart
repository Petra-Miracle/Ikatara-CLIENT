import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Toggle Masuk / Daftar: indikator aktif bergeser (±250 ms, easeOutCubic).
// Tetap widget kustom (bukan FTabs): FTabs 0.25 menyatukan tab + isi tab, sedangkan
// di sini isi form dianimasikan terpisah dan tampilan login harus tetap sama.
class AuthSegmentedToggle extends StatelessWidget {
  const AuthSegmentedToggle({super.key, required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final count = labels.length;
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.m)),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment(count == 1 ? 0 : -1 + 2 * selected / (count - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: c.textPrimary, borderRadius: BorderRadius.circular(AppRadius.s)),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.s),
                      onTap: () => onChanged(i),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 15,
                            fontWeight: i == selected ? FontWeight.w700 : FontWeight.w600,
                            color: i == selected ? c.surface : c.textSecondary,
                          ),
                          child: Text(labels[i]),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
