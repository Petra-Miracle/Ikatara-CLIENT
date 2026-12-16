import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/agent_avatar.dart';
import '../features/activity_log/presentation/activity_log_screen.dart';
import '../features/approvals/presentation/approvals_screen.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/stores/presentation/onboarding_screen.dart';
import '../features/chat/presentation/card_gallery_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/help/presentation/help_screen.dart';
import '../features/imports/presentation/imports_screen.dart';
import '../features/listing_drafts/presentation/listing_drafts_screen.dart';
import '../features/production/presentation/production_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/store_rules/presentation/store_rules_screen.dart';
import '../features/stores/presentation/stores_screen.dart';
import 'routes.dart';

/// Ke mana router harus mengalihkan, berdasarkan status sesi.
/// Dipisah supaya bisa dites tanpa widget.
String? authRedirect({required bool loading, required bool loggedIn, required String location, bool newUser = false}) {
  final atAuth = location == AppRoutes.login || location == AppRoutes.forgotPassword;
  final atSplash = location == AppRoutes.splash;
  if (loading) return atSplash ? null : AppRoutes.splash;
  if (!loggedIn) return atAuth ? null : AppRoutes.login;
  // go() mengganti tumpukan: tombol back tidak kembali ke layar Masuk.
  if (newUser) return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
  if (atAuth || atSplash || location == AppRoutes.onboarding) return AppRoutes.chat;
  return null;
}

/// Rute aplikasi. `/` = room chat; layar lain dibuka dari side drawer.
/// Belum masuk → layar Masuk; token habis (401) → kembali ke layar Masuk.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      return authRedirect(
        loading: session.isLoading && !session.hasValue,
        loggedIn: session.value != null,
        newUser: session.value?.isNewUser ?? false,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const _SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const AuthScreen()),
      // `extra` = email yang sudah diketik di layar Masuk.
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, state) => ForgotPasswordScreen(initialEmail: state.extra is String ? state.extra! as String : ''),
      ),
      GoRoute(path: AppRoutes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: AppRoutes.chat, builder: (_, _) => const ChatScreen()),
      GoRoute(path: AppRoutes.dashboard, builder: (_, _) => const DashboardScreen()),
      GoRoute(path: AppRoutes.approvals, builder: (_, _) => const ApprovalsScreen()),
      GoRoute(path: AppRoutes.production, builder: (_, _) => const ProductionScreen()),
      GoRoute(path: AppRoutes.storeRules, builder: (_, _) => const StoreRulesScreen()),
      GoRoute(path: AppRoutes.activityLog, builder: (_, _) => const ActivityLogScreen()),
      GoRoute(path: AppRoutes.stores, builder: (_, _) => const StoresScreen()),
      GoRoute(path: AppRoutes.listingDrafts, builder: (_, _) => const ListingDraftsScreen()),
      GoRoute(path: AppRoutes.imports, builder: (_, _) => const ImportsScreen()),
      GoRoute(path: AppRoutes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(path: AppRoutes.help, builder: (_, _) => const HelpScreen()),
      if (kDebugMode) GoRoute(path: AppRoutes.cardGallery, builder: (_, _) => const CardGalleryScreen()),
    ],
  );
});

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Semantics(label: 'Memuat', child: const AgentAvatar(size: 56, working: true))),
      );
}
