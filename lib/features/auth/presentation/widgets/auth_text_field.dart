import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Isian timbul untuk layar Masuk/Daftar: sudut membulat, bayangan lembut, nama
/// isian sebagai petunjuk di dalam, ikon kiri, opsional tombol mata. Error → garis tipis merah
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
    final palette = AuthPalette(c);
    OutlineInputBorder border(Color color, [double width = 1.5]) => SoftInputBorder(
      shadows: palette.raisedShadow,
      borderRadius: BorderRadius.circular(AppRadius.l),
      borderSide: BorderSide(color: color, width: width),
    );
    final field = FTextFormField(
      control: .managed(controller: widget.controller),
      // Fokus = garis primary 2, error = garis merah.
      style: .delta(
        color: .delta([.all(palette.raised)]),
        border: .delta([
          .all(border(palette.rim)),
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

/// Garis tepi isian + bayangan timbul. Bayangan digambar di luar bentuk isian
/// saja, jadi tidak menimpa latar dan tidak ikut membungkus teks error.
class SoftInputBorder extends OutlineInputBorder {
  const SoftInputBorder({required this.shadows, super.borderSide, super.borderRadius, super.gapPadding});

  final List<BoxShadow> shadows;

  @override
  SoftInputBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) => SoftInputBorder(
    shadows: shadows,
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
    gapPadding: gapPadding ?? this.gapPadding,
  );

  @override
  SoftInputBorder scale(double t) => SoftInputBorder(
    shadows: [for (final s in shadows) s.scale(t)],
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
    gapPadding: gapPadding * t,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is SoftInputBorder ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is SoftInputBorder ? _lerp(this, b, t) : super.lerpTo(b, t);

  static SoftInputBorder _lerp(SoftInputBorder a, SoftInputBorder b, double t) => SoftInputBorder(
    shadows: BoxShadow.lerpList(a.shadows, b.shadows, t)!,
    borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
    borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
    gapPadding: b.gapPadding,
  );

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    final shape = borderRadius.resolve(textDirection).toRRect(rect);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(48))
          ..addRRect(shape),
      );
    for (final s in shadows) {
      canvas.drawRRect(shape.shift(s.offset), s.toPaint());
    }
    canvas.restore();
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) => super == other && other is SoftInputBorder && listEquals(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(super.hashCode, Object.hashAll(shadows));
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
