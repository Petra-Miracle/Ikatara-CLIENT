import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../application/session_controller.dart';
import '../../data/facebook_auth.dart';
import '../../data/google_auth.dart';
import 'auth_text_field.dart';
import 'social_button.dart';

/// Pesan ramah untuk error server/jaringan.
String authErrorMessage(Object error) =>
    error is ApiException ? error.message : 'Ada kendala. Coba lagi.';

/// Pemisah + tombol Google & Facebook (dipakai di Masuk & Daftar). Tombol yang
/// belum dikonfigurasi di build ini tidak ditampilkan; bila keduanya belum,
/// seluruh bagian ini hilang.
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({super.key, required this.dividerLabel, this.onError});

  final String dividerLabel;
  final ValueChanged<String?>? onError;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
  SocialProvider? _busy;

  Future<void> _signIn(SocialProvider provider) async {
    if (_busy != null) return;
    setState(() => _busy = provider);
    widget.onError?.call(null);
    final session = ref.read(sessionProvider.notifier);
    try {
      switch (provider) {
        case SocialProvider.google:
          await session.googleLogin();
        case SocialProvider.facebook:
          await session.facebookLogin();
      }
    } catch (e) {
      widget.onError?.call(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final providers = [
      if (ref.watch(googleAuthProvider).available) SocialProvider.google,
      if (ref.watch(facebookAuthProvider).available) SocialProvider.facebook,
    ];
    if (providers.isEmpty) return const SizedBox.shrink();
    final buttons = [
      for (final p in providers) SocialButton(provider: p, busy: _busy == p, onPressed: () => _signIn(p)),
    ];
    // Berdampingan; bila huruf diperbesar (tidak muat), bertumpuk.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthDivider(label: widget.dividerLabel),
        const SizedBox(height: 20),
        if (stacked)
          for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(height: 12), b]
        else
          Row(
            children: [
              for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
            ],
          ),
      ],
    );
  }
}

class SignInForm extends ConsumerStatefulWidget {
  const SignInForm({super.key});

  @override
  ConsumerState<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends ConsumerState<SignInForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!validateAndReveal(_form)) return;
    setState(() => _busy = true);
    try {
      await ref.read(sessionProvider.notifier).login(_email.text, _password.text);
      // Router otomatis pindah ke room chat.
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _email,
              label: 'Email',
              icon: FLucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: AuthValidators.email,
              onSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _password,
              focusNode: _passwordFocus,
              label: 'Kata sandi',
              icon: FLucideIcons.lock,
              password: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              validator: (v) => AuthValidators.required(v, 'Kata sandi'),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[AuthErrorBanner(message: _error!), const SizedBox(height: 12)],
            AuthPrimaryButton(label: 'Masuk', busy: _busy, onPressed: _submit),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.push(AppRoutes.forgotPassword, extra: _email.text.trim()),
                child: Text(
                  'Lupa kata sandi?',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.primary),
                ),
              ),
            ),
            const SizedBox(height: 16),
            AlternativeSignIn(dividerLabel: 'atau masuk dengan', onError: (m) => setState(() => _error = m)),
          ],
        ),
      ),
    );
  }
}
