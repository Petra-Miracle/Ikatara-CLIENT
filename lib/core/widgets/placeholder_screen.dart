import 'package:flutter/material.dart';

import 'ik_ui.dart';
import 'state_views.dart';

/// Layar sementara untuk fitur yang belum dibangun (fase UI).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.icon, required this.subtitle, this.drawer});

  final String title;
  final IconData icon;
  final String subtitle;

  /// Drawer menu; bila ada, kiri atas menampilkan ☰ (bukan panah kembali).
  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: drawer,
      appBar: AppBar(leading: drawer == null ? null : const IkMenuButton(), title: Text(title)),
      body: Center(child: EmptyState(title: 'Segera hadir', subtitle: subtitle, icon: icon)),
    );
  }
}
