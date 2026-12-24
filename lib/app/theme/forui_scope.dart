import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import 'forui_theme.dart';

/// `builder` untuk `MaterialApp`: memasang tema Forui (mengikuti kecerahan
/// tema Material), wadah toast, dan grup tooltip. Dipakai juga oleh test
/// supaya widget Forui selalu punya `FTheme`/`FToaster` di atasnya.
Widget ikataraAppBuilder(BuildContext context, Widget? child) => FTheme(
  data: foruiThemeFor(Theme.brightnessOf(context)),
  child: FToaster(child: FTooltipGroup(child: child ?? const SizedBox.shrink())),
);
