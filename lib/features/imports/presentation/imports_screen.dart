import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class ImportsScreen extends StatelessWidget {
  const ImportsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Unggah laporan',
        icon: LucideIcons.fileSpreadsheet,
        subtitle: 'Unggah laporan pesanan dari Seller Centre untuk dianalisis.',
      );
}
