import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Isian layar Masuk/Daftar: kotak bergaris tipis, sudut membulat, nama isian
/// sebagai petunjuk di dalam, ikon kiri, opsional tombol mata. Error → garis tipis merah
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
    final c = context.ikatara;
    OutlineInputBorder border(Color color, [double width = 1.2]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.m),
      borderSide: BorderSide(color: color, width: width),
    );
    final field = FTextFormField(
      control: .managed(controller: widget.controller),
      // Fokus = garis primary 2, error = garis merah.
      style: .delta(
        color: .delta([.all(c.surface)]),
        border: .delta([
          .all(border(c.border)),
          .exact({.focused}, border(c.primary, 2)),
          .exact({.error}, border(c.riskHigh)),
          .exact({.error.and(.focused)}, border(c.riskHigh, 2)),
        ]),
        contentPadding: .value(const EdgeInsets.symmetric(horizontal: 4, vertical: 18)),
      ),
      hint: widget.label,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: widget.password && _obscure,
      enableSuggestions: !widget.password,
      autocorrect: !widget.password,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      maxLength: widget.maxLength,
      counterBuilder: (_, _, _, _) => null,
      onSubmit: widget.onSubmitted,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUnfocus,
      clearable: (_) => false,
      prefixBuilder: (context, style, variants) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
        child: Icon(widget.icon, size: 20, color: c.textSecondary),
      ),
      suffixBuilder: widget.password
          // IconButton Material dipakai karena butuh tooltip + target 48dp.
          ? (context, style, variants) => IconButton(
              tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
              icon: Icon(_obscure ? FLucideIcons.eye : FLucideIcons.eyeOff, size: 20, color: c.textSecondary),
              onPressed: () => setState(() => _obscure = !_obscure),
            )
          : null,
    );
    // Petunjuk hilang setelah diisi; pembaca layar tetap butuh nama isian.
    return Semantics(
      label: widget.label,
      // Garis tepi dari tema Material (enabledBorder/focusedBorder) dikosongkan
      // karena selalu menang atas garis tepi di `style` Forui.
      child: Theme(
        data: Theme.of(context).copyWith(inputDecorationTheme: const InputDecorationThemeData()),
        child: field,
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
    if (!_email.hasMatch(value)) return 'Format email belum benar.';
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

/// Validasi semua isian. Bila ada yang salah, gulir ke isian salah pertama
/// supaya penjual langsung melihat yang perlu diperbaiki.
bool validateAndReveal(GlobalKey<FormState> form) {
  final invalid = form.currentState?.validateGranularly();
  if (invalid == null) return false;
  if (invalid.isEmpty) return true;
  final target = invalid.first.context;
  Scrollable.ensureVisible(
    target,
    alignment: 0.2,
    duration: MediaQuery.disableAnimationsOf(target) ? Duration.zero : const Duration(milliseconds: 200),
  );
  return false;
}
