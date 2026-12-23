import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';
import 'widgets/auth_hero.dart';
import 'widgets/auth_segmented_toggle.dart';
import 'widgets/sign_in_form.dart';
import 'widgets/sign_up_form.dart';

/// Layar Masuk & Daftar: hero gelap (±38%) + kartu melengkung (radius 32).
/// Setelah berhasil, router membuka room chat (akun lama) atau
/// "Hubungkan toko" (akun baru), tanpa bisa kembali ke sini dengan back.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.initialTab = 0});

  /// 0 = Masuk, 1 = Daftar.
  final int initialTab;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late var _tab = widget.initialTab;

  static const _titles = [
    ('Selamat datang kembali.', 'Asistenmu sudah menunggu, ayo cek tokomu.'),
    ('Mulai jualan lebih ringan.', 'Satu asisten untuk semua toko marketplace-mu.'),
  ];

  void _switch(int tab) {
    if (tab == _tab) return;
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final (title, subtitle) = _titles[_tab];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar transparan, ikon terang di atas hero gelap.
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AuthHeroColors.bottom,
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight = constraints.maxHeight * (keyboardOpen ? 0.24 : 0.38);
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight + AppRadius.xl,
                  child: AuthHero(title: title, subtitle: subtitle, compact: keyboardOpen),
                ),
                Positioned.fill(
                  top: heroHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.paddingOf(context).bottom),
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthSegmentedToggle(labels: const ['Masuk', 'Daftar'], selected: _tab, onChanged: _switch),
                            const SizedBox(height: 20),
                            // Kedua form tetap hidup (IndexedStack) supaya isian tidak hilang saat pindah tab.
                            IndexedStack(
                              index: _tab,
                              sizing: StackFit.loose,
                              children: [
                                Visibility(
                                  visible: _tab == 0,
                                  maintainState: true,
                                  child: SignInForm(onSwitchToSignUp: () => _switch(1)),
                                ),
                                Visibility(
                                  visible: _tab == 1,
                                  maintainState: true,
                                  child: SignUpForm(onSwitchToSignIn: () => _switch(0)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
