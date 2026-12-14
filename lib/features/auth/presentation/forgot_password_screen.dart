import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/assets.dart';

import '../../../app/theme.dart';
import '../application/session_controller.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/sign_in_form.dart' show authErrorMessage;
import 'widgets/social_button.dart';
import '../../../core/widgets/ik_ui.dart';

/// Lupa kata sandi: (1) email → kode 6 angka dikirim; (2) kode + sandi baru →
/// langsung masuk. Router lalu membuka room chat.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  var _codeSent = false;
  var _busy = false;
  String? _info;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!(_emailForm.currentState?.validate() ?? false)) return;
    await _run(() async {
      final message = await ref.read(authRepositoryProvider).requestPasswordReset(_email.text);
      if (mounted) {
        setState(() {
          _codeSent = true;
          _info = message;
        });
      }
    });
  }

  Future<void> _reset() async {
    if (!(_resetForm.currentState?.validate() ?? false)) return;
    await _run(
      () => ref
          .read(sessionProvider.notifier)
          .resetPassword(email: _email.text, code: _code.text, password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa kata sandi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              _codeSent
                  ? 'Masukkan kode 6 angka dari email, lalu buat kata sandi baru.'
                  : 'Tulis email akunmu. Kami kirim kode 6 angka untuk mengganti kata sandi.',
              style: TextStyle(fontSize: 15, color: c.textSecondary),
            ),
            const SizedBox(height: 20),
            Form(
              key: _emailForm,
              child: AuthTextField(
                controller: _email,
                label: 'Email',
                icon: FLucideIcons.mail,
                enabled: !_codeSent,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.done,
                validator: AuthValidators.email,
                onSubmitted: (_) => _sendCode(),
              ),
            ),
            if (_info != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(FLucideIcons.mailCheck, size: 20, color: c.riskLow),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_info!, style: TextStyle(fontSize: 14, color: c.textPrimary)),
                  ),
                ],
              ),
            ],
            if (_codeSent) ...[
              const SizedBox(height: 16),
              Form(
                key: _resetForm,
                child: Column(
                  children: [
                    AuthTextField(
                      controller: _code,
                      label: 'Kode 6 angka',
                      icon: FLucideIcons.hash,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      maxLength: 6,
                      validator: (v) => RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : 'Kode berisi 6 angka.',
                    ),
                    const SizedBox(height: 12),
                    AuthTextField(
                      controller: _password,
                      label: 'Kata sandi baru',
                      icon: FLucideIcons.lock,
                      password: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      validator: AuthValidators.password,
                      onSubmitted: (_) => _reset(),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (_error != null) ...[AuthErrorBanner(message: _error!), const SizedBox(height: 12)],
            AuthPrimaryButton(
              label: _codeSent ? 'Simpan kata sandi baru' : 'Kirim kode',
              busy: _busy,
              onPressed: _codeSent ? _reset : _sendCode,
            ),
            if (_codeSent)
              IkButton(
                variant: IkButtonVariant.ghost,
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _codeSent = false;
                        _info = null;
                        _error = null;
                        _code.clear();
                      }),
                child: const Text('Ganti email / kirim ulang kode'),
              ),
          ],
        ),
      ),
    );
  }
}
