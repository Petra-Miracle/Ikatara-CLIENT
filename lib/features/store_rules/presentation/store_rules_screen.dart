import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class StoreRulesScreen extends StatelessWidget {
  const StoreRulesScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Aturan toko',
        icon: LucideIcons.shieldCheck,
        subtitle: 'Atur batasan untuk Ikatera dan seberapa banyak aksi yang boleh otomatis.',
      );
}
