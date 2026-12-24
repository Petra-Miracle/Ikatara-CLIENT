import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import 'widgets/auth_hero.dart';
import 'widgets/sign_in_form.dart';
import 'widgets/sign_up_form.dart';

/// Layar Masuk & Daftar bergaya "soft 3D": logo di kotak timbul, isian dan
/// tombol membulat di atas latar lembut. Setelah berhasil, router membuka room
/// chat (akun lama) atau "Hubungkan toko" (akun baru), tanpa bisa kembali ke
/// sini dengan back.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.initialTab = 0});

  /// 0 = Masuk, 1 = Daftar.
  final int initialTab;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late var _tab = widget.initialTab;
  final _scroll = ScrollController();

  static const _titles = [
    ('Selamat Datang Kembali', 'Masuk untuk melanjutkan'),
    ('Buat Akun Baru', 'Satu asisten untuk semua tokomu'),
  ];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _switch(int tab) {
    if (tab == _tab) return;
    FocusScope.of(context).unfocus();
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    final dark = c.isDark;
    final safe = MediaQuery.paddingOf(context);
    final (title, subtitle) = _titles[_tab];
    // HP pendek atau form Daftar yang panjang: logo lebih kecil.
    final small = _tab == 1 || MediaQuery.sizeOf(context).height < 760;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: c.bg,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: AuthPalette(c).background),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                // Bentuk latar ikut bergulir bersama isi, supaya lengkungan
                // birunya tidak pernah lewat di belakang teks.
                child: CustomPaint(
                  painter: AuthBackdropPainter(c),
                  child: Stack(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(28, safe.top + 40, 28, safe.bottom + 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthHero(title: title, subtitle: subtitle, logoSize: small ? 104 : 144),
                            const SizedBox(height: 24),
                            // Kedua form tetap hidup (IndexedStack) supaya isian tidak hilang saat berpindah.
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
                      Positioned(
                        top: safe.top + 12,
                        right: 20,
                        child: AuthRaisedBox(
                          radius: AppRadius.m,
                          child: IconButton(
                            tooltip: dark ? 'Ganti ke mode terang' : 'Ganti ke mode gelap',
                            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            icon: Icon(dark ? FLucideIcons.sun : FLucideIcons.moon, size: 20, color: c.textPrimary),
                            onPressed: () =>
                                ref.read(themeModeProvider.notifier).set(dark ? ThemeMode.light : ThemeMode.dark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
