import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme.dart';
import 'package:ikatara/app/theme/forui_scope.dart';
import 'package:ikatara/core/widgets/marketplace_chip.dart';
import 'package:ikatara/features/auth/application/session_controller.dart';
import 'package:ikatara/features/stores/data/account_repository.dart';
import 'package:ikatara/features/stores/presentation/onboarding_screen.dart';

import 'fakes.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Hubungkan toko: sapaan, 3 toko simulasi, tombol (360dp ${dark ? 'gelap' : 'terang'})', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 1400 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final fakes = Fakes();
      fakes.account.storesValue = StoresOverview.fromJson({
        'stores': [
          {'id': 's1', 'name': 'Toko Tenun Ikat Mama Ria Sumba Timur Asli', 'marketplace': 'SHOPEE', 'mode': 'SIMULATED', 'productCount': 0, 'orderCount': 0},
          {'id': 's2', 'name': 'Tenun Mama Ria', 'marketplace': 'TOKOPEDIA', 'mode': 'SIMULATED', 'productCount': 0, 'orderCount': 0},
          {'id': 's3', 'name': 'Mama Ria Official', 'marketplace': 'TIKTOK_SHOP', 'mode': 'SIMULATED', 'productCount': 0, 'orderCount': 0},
        ],
        'products': const [],
      });
      final container = ProviderContainer(overrides: fakes.overrides);
      addTearDown(container.dispose);
      await container.read(sessionProvider.future);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: ikateraAppBuilder,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: const OnboardingScreen(),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Halo, Mama Ria!'), findsOneWidget);
      expect(find.text('Toko Tenun Ikat Mama Ria Sumba Timur Asli'), findsOneWidget);
      expect(find.text('Tenun Mama Ria'), findsOneWidget);
      expect(find.text('Mama Ria Official'), findsOneWidget);
      expect(find.byType(MarketplaceChip), findsNWidgets(3));
      expect(find.text('Mode simulasi'), findsOneWidget);
      expect(find.text('Mulai ngobrol'), findsOneWidget);
      expect(find.text('Unggah laporan penjualan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
