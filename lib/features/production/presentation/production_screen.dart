import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class ProductionScreen extends StatelessWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Rencana produksi',
        icon: LucideIcons.factory,
        subtitle: 'Rencana produksi yang kamu simpan akan tampil di sini.',
      );
}
