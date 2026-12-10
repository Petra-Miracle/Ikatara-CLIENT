import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Persetujuan',
        icon: LucideIcons.hand,
        subtitle: 'Semua aksi yang menunggu persetujuanmu akan dikumpulkan di sini.',
      );
}
