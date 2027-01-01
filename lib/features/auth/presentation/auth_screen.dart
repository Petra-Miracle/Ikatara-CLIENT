import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../../../app/theme_mode.dart';
import '../../../core/widgets/agent_avatar.dart';
import 'widgets/sign_in_form.dart';
import 'widgets/sign_up_form.dart';

/// Layar Masuk & Daftar: kepala bergradasi biru → violet (nama Ikatara + ajakan
/// pindah Masuk/Daftar), lalu lembar putih membulat berisi form. Setelah
/// berhasil, router membuka room chat (akun lama) atau "Hubungkan toko" (akun
/// baru), tanpa bisa kembali ke sini dengan back.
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
    ('Selamat datang', 'Masuk ke tokomu'),
    ('Daftar gratis', 'Cukup satu menit'),
  ];

  // (pertanyaan, tombol) di kepala layar.
  static const _switchPrompts = [
    ('Belum punya akun?', 'Daftar'),
    ('Sudah punya akun?', 'Masuk'),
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
    final c = context.ikatara;
    final safe = MediaQuery.paddingOf(context);
    final (title, subtitle) = _titles[_tab];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    // Tablet / HP mendatar: lembar form tidak melebar ke seluruh layar.
    const maxSheetWidth = 520.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ikon status bar di atas gradasi: terang di mode terang, gelap di mode gelap
      // (gradasi mode gelap berwarna muda).
      value: (c.isDark ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: c.surface,
        body: SingleChildScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Stack(
            children: [
              // Gradasi ikut bergulir; di bawah lembar, warnanya sama dengan latar.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: safe.top + 340,
                child: DecoratedBox(decoration: BoxDecoration(gradient: AuthPalette(c).header)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AuthHeader(
                    topInset: safe.top,
                    prompt: _switchPrompts[_tab],
                    onSwitch: () => _switch(1 - _tab),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: maxSheetWidth),
                      child: _Sheet(
                        bottomInset: safe.bottom,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AnimatedSwitcher(
                              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                              child: Column(
                                key: ValueKey(title),
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700, color: c.textPrimary),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 16, color: c.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            // Kedua form tetap hidup (IndexedStack) supaya isian tidak hilang saat berpindah.
                            IndexedStack(
                              index: _tab,
                              sizing: StackFit.loose,
                              children: [
                                Visibility(visible: _tab == 0, maintainState: true, child: const SignInForm()),
                                Visibility(visible: _tab == 1, maintainState: true, child: const SignUpForm()),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kepala bergradasi: tombol tema + "Belum punya akun? [Daftar]", lalu nama Ikatara.
class _AuthHeader extends ConsumerWidget {
  const _AuthHeader({required this.topInset, required this.prompt, required this.onSwitch});

  final double topInset;
  final (String, String) prompt;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.ikatara;
    final fg = c.onPrimary;
    final dark = c.isDark;
    final (question, action) = prompt;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, topInset + 8, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: dark ? 'Ganti ke mode terang' : 'Ganti ke mode gelap',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(dark ? FLucideIcons.sun : FLucideIcons.moon, size: 22, color: fg),
                onPressed: () => ref.read(themeModeProvider.notifier).set(dark ? ThemeMode.light : ThemeMode.dark),
              ),
              const SizedBox(width: 8),
              // Teks pertanyaan boleh turun baris bila huruf diperbesar; tombol tetap utuh.
              Expanded(
                child: Text(
                  question,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 15, color: fg),
                ),
              ),
              const SizedBox(width: 10),
              _HeaderPillButton(label: action, onPressed: onSwitch),
            ],
          ),
          const SizedBox(height: 28),
          Semantics(
            label: 'Ikatara',
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Sama dengan ikon aplikasi: monogram "ik" di kotak indigo.
                DecoratedBox(
                  decoration: BoxDecoration(color: IkataraBrand.indigo, borderRadius: BorderRadius.circular(AppRadius.m)),
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: IkataraMonogram(size: 40, onDark: true),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Ikatara',
                    style: TextStyle(fontSize: 38, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.5, color: fg),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }
}

/// Tombol kecil "Daftar"/"Masuk" di kepala layar.
class _HeaderPillButton extends StatelessWidget {
  const _HeaderPillButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    final radius = BorderRadius.circular(AppRadius.s);
    return Semantics(
      button: true,
      child: Material(
        // Latar solid (bukan putih tembus) supaya teks tetap ≥4,5:1.
        color: c.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Center(
                widthFactor: 1,
                child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.primary)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lembar form: sudut atas membulat, dengan lapisan tipis di belakangnya
/// (kesan kartu bertumpuk).
class _Sheet extends StatelessWidget {
  const _Sheet({required this.child, required this.bottomInset});

  final Widget child;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    const radius = BorderRadius.vertical(top: Radius.circular(AppRadius.xl));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Container(
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.35),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.l)),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(color: c.surface, borderRadius: radius),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 32, 24, bottomInset + 24),
            child: child,
          ),
        ),
      ],
    );
  }
}
