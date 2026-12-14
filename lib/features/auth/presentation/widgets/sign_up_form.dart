import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../application/session_controller.dart';
import 'auth_text_field.dart';
import 'legal_sheet.dart';
import 'sign_in_form.dart';
import 'social_button.dart';
import 'package:forui/forui.dart';
import '../../../../core/widgets/ik_ui.dart';

class SignUpForm extends ConsumerStatefulWidget {
  const SignUpForm({super.key, required this.onSwitchToSignIn});

  final VoidCallback onSwitchToSignIn;

  @override
  ConsumerState<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends ConsumerState<SignUpForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _store = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final _termsTap = TapGestureRecognizer()..onTap = () => showLegalSheet(context, LegalDoc.terms);
  late final _privacyTap = TapGestureRecognizer()..onTap = () => showLegalSheet(context, LegalDoc.privacy);
  var _agreed = false;
  var _agreeError = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _store, _email, _password, _confirm]) {
      c.dispose();
    }
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final valid = _form.currentState?.validate() ?? false;
    setState(() {
      _error = null;
      _agreeError = !_agreed;
    });
    if (!valid || !_agreed) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(sessionProvider.notifier)
          .register(name: _name.text, storeName: _store.text, email: _email.text, password: _password.text);
      // Router membuka layar "Hubungkan toko" (pengguna baru).
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    const gap = SizedBox(height: 12);
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _name,
              label: 'Nama lengkap',
              icon: FLucideIcons.user,
              maxLength: 80,
              autofillHints: const [AutofillHints.name],
              validator: (v) => AuthValidators.minChars(v, 'Nama', 2),
            ),
            gap,
            AuthTextField(
              controller: _store,
              label: 'Nama toko',
              icon: FLucideIcons.store,
              maxLength: 60,
              validator: (v) => AuthValidators.minChars(v, 'Nama toko', 2),
            ),
            gap,
            AuthTextField(
              controller: _email,
              label: 'Email',
              icon: FLucideIcons.mail,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: AuthValidators.email,
            ),
            gap,
            AuthTextField(
              controller: _password,
              label: 'Kata sandi',
              icon: FLucideIcons.lock,
              password: true,
              autofillHints: const [AutofillHints.newPassword],
              validator: AuthValidators.password,
            ),
            gap,
            AuthTextField(
              controller: _confirm,
              label: 'Ulangi kata sandi',
              icon: FLucideIcons.lockKeyhole,
              password: true,
              textInputAction: TextInputAction.done,
              validator: (v) {
                if ((v ?? '').isEmpty) return 'Ulangi kata sandi wajib diisi.';
                return v == _password.text ? null : 'Kata sandi tidak sama.';
              },
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: IkButton.minHeight,
                  height: IkButton.minHeight,
                  child: Center(
                    child: FCheckbox(
                      value: _agreed,
                      // Pesan error ditampilkan di bawah baris; di sini hanya menandai status error.
                      error: _agreeError ? const SizedBox.shrink() : null,
                      semanticsLabel: 'Saya setuju dengan Syarat dan Kebijakan Privasi',
                      onChange: (v) => setState(() {
                        _agreed = v;
                        if (_agreed) _agreeError = false;
                      }),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 15, color: c.textPrimary),
                        children: [
                          const TextSpan(text: 'Saya setuju dengan '),
                          TextSpan(
                            text: 'Syarat',
                            style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                            recognizer: _termsTap,
                          ),
                          const TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Kebijakan Privasi',
                            style: TextStyle(color: c.primary, fontWeight: FontWeight.w700),
                            recognizer: _privacyTap,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_agreeError)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 4),
                child: Text(
                  'Centang persetujuan dulu untuk membuat akun.',
                  style: TextStyle(fontSize: 14, color: c.riskHigh),
                ),
              ),
            const SizedBox(height: 8),
            if (_error != null) ...[AuthErrorBanner(message: _error!), const SizedBox(height: 12)],
            AuthPrimaryButton(label: 'Buat akun', busy: _busy, onPressed: _submit),
            const SizedBox(height: 20),
            AlternativeSignIn(onError: (m) => setState(() => _error = m)),
            const SizedBox(height: 8),
            AuthSwitchPrompt(question: 'Sudah punya akun? ', action: 'Masuk', onTap: widget.onSwitchToSignIn),
          ],
        ),
      ),
    );
  }
}
