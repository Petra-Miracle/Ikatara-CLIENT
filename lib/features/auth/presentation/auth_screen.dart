import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/agent_avatar.dart';
import '../application/session_controller.dart';

/// Layar Masuk. Setelah berhasil, router otomatis membuka room chat.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  /// Email akun demo hasil seed backend (password ada di halaman rilis / README).
  static const demoEmail = 'mama.ria@ikatera.test';

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  var _busy = false;
  var _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(sessionProvider.notifier).login(_email.text, _password.text);
      // Router mengalihkan ke chat setelah sesi berubah.
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Terjadi kesalahan. Coba lagi sebentar lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useDemo() {
    _email.text = LoginScreen.demoEmail;
    _passwordFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: AgentAvatar(size: 48)),
                      const SizedBox(height: 16),
                      GradientText('Masuk ke Ikatera', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2)),
                      const SizedBox(height: 6),
                      Text('Asisten untuk semua toko marketplace-mu.', style: TextStyle(fontSize: 16, color: c.textSecondary)),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _email,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(LucideIcons.mail)),
                        validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang benar.' : null,
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        focusNode: _passwordFocus,
                        enabled: !_busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(LucideIcons.lock),
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                            icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Masukkan password.' : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(LucideIcons.circleAlert, size: 18, color: c.riskHigh),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_error!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.riskHigh)),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: c.onPrimary))
                            : const Text('Masuk'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _busy ? null : _useDemo, child: const Text('Pakai akun demo')),
                      const SizedBox(height: 8),
                      Text(
                        'Akun demo memakai data simulasi. Password-nya ada di halaman rilis aplikasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: c.textSecondary),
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
