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

/// Baris "ATAU LANJUT DENGAN" + Google (dipakai di Masuk & Daftar). Tanpa
/// Client ID Google di build ini, seluruh baris tidak ditampilkan.
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({super.key, this.remember = true, this.onError});

  final bool remember;
  final ValueChanged<String?>? onError;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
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

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(googleAuthProvider).available) return const SizedBox.shrink();
    return Column(
      children: [
        const AuthDivider(),
        const SizedBox(height: 16),
        SocialButton(
          label: 'Google',
          // Huruf biasa, bukan logo resmi (AGENTS.md: tanpa merek perusahaan lain).
          symbol: ExcludeSemantics(
            child: Text(
              'G',
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: context.ikatara.primary),
            ),
          ),
          busy: _googleBusy,
          onPressed: _google,
        ),
      ],
    );
  }
}

/// Teks "Baru di Ikatara? Daftar" / "Sudah punya akun? Masuk".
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
                // Label dibuat terpisah: label bawaan FCheckbox memakan satu baris penuh.
                MergeSemantics(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _remember = !_remember),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: IkButton.minHeight),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 4),
                          FCheckbox(value: _remember, onChange: (v) => setState(() => _remember = v)),
                          const SizedBox(width: 10),
                          Text('Ingat saya', style: TextStyle(fontSize: 15, color: c.textPrimary)),
                        ],
                      ),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(IkButton.minHeight, IkButton.minHeight),
                  ),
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
            AuthSwitchPrompt(question: 'Baru di Ikatara? ', action: 'Daftar', onTap: widget.onSwitchToSignUp),
          ],
        ),
      ),
    );
  }
}
