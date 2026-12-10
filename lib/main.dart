import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/realtime_bridge.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'app/theme_mode.dart';

void main() {
  runApp(const ProviderScope(child: IkateraApp()));
}

class IkateraApp extends ConsumerWidget {
  const IkateraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Event real-time (pesanan masuk, persetujuan) selama penjual masuk.
    ref.watch(realtimeBridgeProvider);
    return MaterialApp.router(
      title: 'Ikatera',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
