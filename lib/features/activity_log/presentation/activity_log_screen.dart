import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Riwayat aktivitas',
        icon: LucideIcons.history,
        subtitle: 'Semua aksi Ikatera, yang otomatis maupun yang kamu setujui, tercatat di sini.',
      );
}
