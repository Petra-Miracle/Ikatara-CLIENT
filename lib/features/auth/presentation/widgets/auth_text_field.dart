import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme.dart';

/// Field "filled" untuk layar Masuk/Daftar: latar abu, tanpa garis, radius 16,
/// ikon kiri, opsional tombol mata untuk kata sandi. Error → garis tipis merah
/// + teks di bawah field (≥14sp). Validasi saat field ditinggalkan, lalu ulang
/// setiap isi berubah, sehingga error hilang begitu isinya benar.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.password = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.onSubmitted,
    this.focusNode,
    this.enabled = true,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final FormFieldValidator<String>? validator;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final bool enabled;
  final int? maxLength;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  var _obscure = true;

  @override
  Widget build(BuildContext context) {
    final c = context.ikatera;
    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: color == Colors.transparent ? BorderSide.none : BorderSide(color: color, width: width),
        );
    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: widget.password && _obscure,
      enableSuggestions: !widget.password,
      autocorrect: !widget.password,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      maxLength: widget.maxLength,
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUnfocus,
      style: TextStyle(fontSize: 16, color: c.textPrimary),
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: TextStyle(fontSize: 15, color: c.textSecondary),
        floatingLabelStyle: TextStyle(fontSize: 14, color: c.textSecondary),
        filled: true,
        fillColor: c.surfaceMuted,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        prefixIcon: Icon(widget.icon, size: 20, color: c.textSecondary, semanticLabel: null),
        suffixIcon: widget.password
            ? IconButton(
                tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                icon: Icon(_obscure ? LucideIcons.eye : LucideIcons.eyeOff, size: 20, color: c.textSecondary),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
        errorStyle: TextStyle(fontSize: 14, color: c.riskHigh),
        errorMaxLines: 2,
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        disabledBorder: border(Colors.transparent),
        focusedBorder: border(c.primary, 2),
        errorBorder: border(c.riskHigh),
        focusedErrorBorder: border(c.riskHigh, 2),
      ),
    );
  }
}

/// Validasi bersama (pesan bahasa Indonesia sederhana).
class AuthValidators {
  const AuthValidators._();

  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email wajib diisi.';
    if (!_email.hasMatch(value)) return 'Format email belum benar, contoh: nama@gmail.com';
    return null;
  }

  static String? password(String? v) {
    if ((v ?? '').isEmpty) return 'Kata sandi wajib diisi.';
    if (v!.length < 8) return 'Kata sandi minimal 8 karakter.';
    return null;
  }

  /// Untuk login: hanya wajib diisi (akun lama bisa punya sandi < 8).
  static String? required(String? v, String label) => (v ?? '').trim().isEmpty ? '$label wajib diisi.' : null;

  static String? minChars(String? v, String label, int min) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return '$label wajib diisi.';
    if (value.length < min) return '$label minimal $min huruf.';
    return null;
  }
}
