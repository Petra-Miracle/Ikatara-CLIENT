import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Ringkasan',
        icon: LucideIcons.chartColumn,
        subtitle: 'Ringkasan omzet semua toko akan tampil di sini.',
      );
}
