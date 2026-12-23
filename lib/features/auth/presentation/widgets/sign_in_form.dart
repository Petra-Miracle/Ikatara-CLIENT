import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../application/session_controller.dart';
import '../../data/google_auth.dart';
import 'auth_text_field.dart';
import 'social_button.dart';
import 'package:forui/forui.dart';
import '../../../../core/widgets/ik_ui.dart';

/// Pesan ramah untuk error server/jaringan.
String authErrorMessage(Object error) =>
    error is ApiException ? error.message : 'Ada kendala. Coba lagi.';

/// Baris "ATAU LANJUT DENGAN" + Google & Akun Demo (dipakai di kedua tab).
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({super.key, this.remember = true, this.onError});

  final bool remember;
  final ValueChanged<String?>? onError;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
  var _demoBusy = false;
  var _googleBusy = false;

  Future<void> _google() async {
    setState(() => _googleBusy = true);
    widget.onError?.call(null);
    try {
      await ref.read(sessionProvider.notifier).googleLogin(remember: widget.remember);
    } catch (e) {
      widget.onError?.call(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _demo() async {
    setState(() => _demoBusy = true);
    widget.onError?.call(null);
    try {
      await ref.read(sessionProvider.notifier).demoLogin(remember: widget.remember);
    } catch (e) {
      widget.onError?.call(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _demoBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const AuthDivider(),
      const SizedBox(height: 16),
      Row(
        children: [
          // Tanpa Client ID Google di build ini, tombolnya tidak ditampilkan.
          if (ref.watch(googleAuthProvider).available) ...[
            Expanded(
              child: SocialButton(label: 'Google', icon: FLucideIcons.circleUserRound, busy: _googleBusy, onPressed: _google),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: SocialButton(label: 'Akun Demo', icon: FLucideIcons.keyRound, busy: _demoBusy, onPressed: _demo),
          ),
        ],
      ),
    ],
  );
}

/// Teks "Baru di Ikatara? Buat akun" / "Sudah punya akun? Masuk".
class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({super.key, required this.question, required this.action, required this.onTap});

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatara;
    return Center(
      child: IkButton(
        variant: IkButtonVariant.ghost,
        onPressed: onTap,
        child: Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 15, color: c.textSecondary, fontWeight: FontWeight.w400),
            children: [
              TextSpan(text: question),
              TextSpan(
                text: action,
                style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SignInForm extends ConsumerStatefulWidget {
  const SignInForm({super.key, required this.onSwitchToSignUp});

  final VoidCallback onSwitchToSignUp;

  @override
  ConsumerState<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends ConsumerState<SignInForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  var _remember = true;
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
      await ref.read(sessionProvider.notifier).login(_email.text, _password.text, remember: _remember);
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
            const SizedBox(height: 4),
            // Wrap (bukan Row): bila teks diperbesar dan tidak muat satu baris,
            // "Lupa kata sandi?" turun ke baris berikutnya, tidak meluap.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: IkButton.minHeight),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 1,
                    child: FCheckbox(
                      value: _remember,
                      onChange: (v) => setState(() => _remember = v),
                      label: Text('Ingat saya', style: TextStyle(fontSize: 15, color: c.textPrimary)),
                    ),
                  ),
                ),
                IkButton(
                  variant: IkButtonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.forgotPassword, extra: _email.text.trim()),
                  child: Text(
                    'Lupa kata sandi?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_error != null) ...[AuthErrorBanner(message: _error!), const SizedBox(height: 12)],
            AuthPrimaryButton(label: 'Masuk', busy: _busy, onPressed: _submit),
            const SizedBox(height: 20),
            AlternativeSignIn(remember: _remember, onError: (m) => setState(() => _error = m)),
            const SizedBox(height: 8),
            AuthSwitchPrompt(question: 'Baru di Ikatara? ', action: 'Buat akun', onTap: widget.onSwitchToSignUp),
          ],
        ),
      ),
    );
  }
}
