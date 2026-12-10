import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Bantuan',
        icon: LucideIcons.circleHelp,
        subtitle: 'Panduan memakai Ikatera dan contoh perintah /ikatera.',
      );
}
