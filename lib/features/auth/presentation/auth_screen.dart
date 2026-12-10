import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Masuk',
        icon: LucideIcons.circleUser,
        subtitle: 'Halaman masuk akun akan tersedia saat server siap.',
      );
}
