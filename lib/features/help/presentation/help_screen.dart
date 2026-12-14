import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../core/widgets/placeholder_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Bantuan',
        icon: FLucideIcons.circleHelp,
        subtitle: 'Panduan memakai Ikatera dan contoh perintah /ikatera.',
      );
}
