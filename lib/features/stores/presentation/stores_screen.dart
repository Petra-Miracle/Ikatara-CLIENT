import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/placeholder_screen.dart';

class StoresScreen extends StatelessWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
        title: 'Toko terhubung',
        icon: LucideIcons.store,
        subtitle: 'Daftar toko Shopee, Tokopedia, dan TikTok Shop milikmu.',
      );
}
