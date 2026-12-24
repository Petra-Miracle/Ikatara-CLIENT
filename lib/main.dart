import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import 'app/realtime_bridge.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'app/theme/forui_scope.dart';
import 'app/theme_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Dibaca sebelum tampilan pertama supaya layar tidak berkedip ke tema lain.
  final themeMode = await loadThemeMode(const DeviceThemeModeStorage());
  runApp(ProviderScope(overrides: [initialThemeModeProvider.overrideWithValue(themeMode)], child: const IkateraApp()));
}

class IkateraApp extends ConsumerWidget {
  const IkateraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Event real-time (pesanan masuk, persetujuan) selama penjual masuk.
    ref.watch(realtimeBridgeProvider);
    return MaterialApp.router(
      title: 'Ikatara',
      debugShowCheckedModeBanner: false,
      // Delegate Forui sudah mencakup Material, Cupertino, dan Widgets.
      locale: const Locale('id'),
      localizationsDelegates: FLocalizations.localizationsDelegates,
      supportedLocales: FLocalizations.supportedLocales,
      // Tema Material tetap AppTheme (bukan `toApproximateMaterialTheme()`):
      // AppTheme membawa token Ikatara, ukuran teks ≥14sp, dan target sentuh
      // ≥48dp yang dipakai widget Material yang sudah ada. Warna Forui
      // dipetakan dari token yang sama, jadi keduanya tetap selaras.
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: ikateraAppBuilder,
    );
  }
}
