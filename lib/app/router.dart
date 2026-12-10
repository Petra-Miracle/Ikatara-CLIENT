import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/activity_log/presentation/activity_log_screen.dart';
import '../features/approvals/presentation/approvals_screen.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/chat/presentation/card_gallery_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/help/presentation/help_screen.dart';
import '../features/imports/presentation/imports_screen.dart';
import '../features/production/presentation/production_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/store_rules/presentation/store_rules_screen.dart';
import '../features/stores/presentation/stores_screen.dart';
import 'routes.dart';

/// Rute aplikasi. `/` = room chat; layar lain dibuka dari side drawer.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.chat,
    routes: [
      GoRoute(path: AppRoutes.chat, builder: (_, _) => const ChatScreen()),
      GoRoute(path: AppRoutes.dashboard, builder: (_, _) => const DashboardScreen()),
      GoRoute(path: AppRoutes.approvals, builder: (_, _) => const ApprovalsScreen()),
      GoRoute(path: AppRoutes.production, builder: (_, _) => const ProductionScreen()),
      GoRoute(path: AppRoutes.storeRules, builder: (_, _) => const StoreRulesScreen()),
      GoRoute(path: AppRoutes.activityLog, builder: (_, _) => const ActivityLogScreen()),
      GoRoute(path: AppRoutes.stores, builder: (_, _) => const StoresScreen()),
      GoRoute(path: AppRoutes.imports, builder: (_, _) => const ImportsScreen()),
      GoRoute(path: AppRoutes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(path: AppRoutes.help, builder: (_, _) => const HelpScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      if (kDebugMode) GoRoute(path: AppRoutes.cardGallery, builder: (_, _) => const CardGalleryScreen()),
    ],
  );
});
