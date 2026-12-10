import 'package:flutter/material.dart';

import 'state_views.dart';

/// Layar sementara untuk fitur yang belum dibangun (fase UI).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.icon, required this.subtitle});

  final String title;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: EmptyState(title: 'Segera hadir', subtitle: subtitle, icon: icon)),
    );
  }
}
