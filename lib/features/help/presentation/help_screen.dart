import 'package:flutter/material.dart';
import 'package:forui/assets.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/placeholder_screen.dart';
import '../../chat/presentation/widgets/app_drawer.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Bantuan',
        icon: FLucideIcons.circleHelp,
        subtitle: 'Panduan memakai Ikatera dan contoh perintah /ikatera.',
        drawer: AppDrawer(current: AppRoutes.help),
      );
}
