import 'package:flutter/material.dart';

/// Token warna Ikatara v2 (AGENTS.md §11.2), diturunkan dari logo di
/// `assets/icons/`. Semua pasangan teks/latar lolos WCAG AA (dites di
/// `test/theme_contrast_test.dart`). Widget TIDAK boleh hard-code warna:
/// ambil dari `context.ikatara` atau `Theme.of(context).colorScheme`.
@immutable
class IkataraColors extends ThemeExtension<IkataraColors> {
  const IkataraColors({
    required this.bg,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.accentText,
    required this.userBubble,
    required this.border,
    required this.riskLow,
    required this.riskMedium,
    required this.riskHigh,
    required this.shopee,
    required this.tokopedia,
    required this.tiktokShop,
    required this.seriesTotal,
    required this.forecast,
  });

  final Color bg;
  final Color surface;

  /// Latar lembut untuk kartu saran, kartu usulan, dsb.
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;

  /// Tombol, tautan, tab aktif.
  final Color primary;
  final Color onPrimary;

  /// Violet brand (badge "Mode simulasi").
  final Color secondary;

  /// Oranye yang aman untuk TEKS (oranye murni hanya di gradasi brand).
  final Color accentText;
  final Color userBubble;
  final Color border;

  /// Warna depan risiko. Latar badge = warna ini dengan opasitas 12%.
  final Color riskLow;
  final Color riskMedium;
  final Color riskHigh;

  /// Identitas warna marketplace: titik chip DAN seri grafik memakai warna
  /// yang sama ("warna mengikuti entitas"). Sengaja BUKAN warna merek resmi,
  /// dan bukan hijau/amber/merah supaya tidak tertukar dengan warna risiko.
  /// Diuji dengan validator palet buta warna (deutan/protan/tritan) untuk
  /// semua pasangan, terang di atas #FFFFFF dan gelap di atas #151B2E:
  /// terang CVD ΔE terburuk 14,7, gelap 10,6 (target ≥8); semuanya ≥3:1.
  final Color shopee;
  final Color tokopedia;
  final Color tiktokShop;

  /// Seri "Semua marketplace" (gabungan). Netral (bukan warna kategori),
  /// selalu diberi label teks; tidak pernah dibedakan dari seri lain lewat
  /// warna saja.
  final Color seriesTotal;

  /// Garis/area PERKIRAAN di grafik prediksi (abu-indigo, selalu putus-putus
  /// + label "Perkiraan"). Kontras ≥4,5:1 sehingga juga aman untuk teks label.
  final Color forecast;

  Color get seriesShopee => shopee;
  Color get seriesTokopedia => tokopedia;
  Color get seriesTiktok => tiktokShop;

  /// Indikator naik/turun (persentase). Memakai warna LOW/HIGH yang sudah
  /// lolos AA sebagai teks, dan SELALU disertai panah + tanda +/−.
  Color get positive => riskLow;
  Color get negative => riskHigh;

  /// AGENTS.md §11.2 menyebut 12%, tetapi pada 12% teks hijau LOW mode terang
  /// hanya 4,48:1 (< AA). 10% memberi ≥4,6:1 dengan tampilan nyaris sama.
  static const double tintAlpha = 0.10;

  /// Latar tipis untuk badge/kartu bertema risiko atau aksen.
  Color tint(Color fg) => Color.alphaBlend(fg.withValues(alpha: tintAlpha), surface);

  /// Apakah token ini set mode gelap (latar gelap).
  bool get isDark => bg.computeLuminance() < 0.2;

  /// Bayangan halus untuk kartu & panel yang mengambang (sistem desain v3).
  /// Warnanya diturunkan dari [textPrimary], bukan kode warna baru. Di mode
  /// gelap bayangan tidak terlihat, jadi kartu cukup memakai garis tepi.
  List<BoxShadow> get cardShadow => isDark
      ? const []
      : [
          BoxShadow(color: textPrimary.withValues(alpha: 0.04), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: textPrimary.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4)),
        ];

  /// Bayangan untuk elemen yang menempel di bawah layar (input chat, sheet).
  List<BoxShadow> get raisedShadow => isDark
      ? const []
      : [BoxShadow(color: textPrimary.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 8))];

  static const light = IkataraColors(
    bg: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF1F8),
    textPrimary: Color(0xFF0C1121),
    textSecondary: Color(0xFF4A5168),
    primary: Color(0xFF2B67E3),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF4E48DC),
    accentText: Color(0xFFA84B14),
    userBubble: Color(0xFFE6EEFC),
    border: Color(0xFFE1E4EE),
    riskLow: Color(0xFF0F7A5F),
    riskMedium: Color(0xFF8A5A00),
    riskHigh: Color(0xFFB3261E),
    shopee: Color(0xFFC4561A),
    tokopedia: Color(0xFF2B67E3),
    tiktokShop: Color(0xFFA6338F),
    seriesTotal: Color(0xFF4A5168),
    forecast: Color(0xFF6E72A8),
  );

  static const dark = IkataraColors(
    bg: Color(0xFF0C1121),
    surface: Color(0xFF151B2E),
    surfaceMuted: Color(0xFF1B2238),
    textPrimary: Color(0xFFEEF1F8),
    textSecondary: Color(0xFFA9B0C6),
    primary: Color(0xFF46A4E8),
    onPrimary: Color(0xFF0C1121),
    secondary: Color(0xFF9B93F5),
    accentText: Color(0xFFF59A5C),
    userBubble: Color(0xFF1E2A4A),
    border: Color(0xFF252C42),
    riskLow: Color(0xFF2DD4A7),
    riskMedium: Color(0xFFF5B544),
    riskHigh: Color(0xFFF2836B),
    shopee: Color(0xFFE36F2A),
    tokopedia: Color(0xFF338CED),
    tiktokShop: Color(0xFFC94FB4),
    seriesTotal: Color(0xFFA9B0C6),
    forecast: Color(0xFF8F94CC),
  );

  @override
  IkataraColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceMuted,
    Color? textPrimary,
    Color? textSecondary,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? accentText,
    Color? userBubble,
    Color? border,
    Color? riskLow,
    Color? riskMedium,
    Color? riskHigh,
    Color? shopee,
    Color? tokopedia,
    Color? tiktokShop,
    Color? seriesTotal,
    Color? forecast,
  }) {
    return IkataraColors(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      secondary: secondary ?? this.secondary,
      accentText: accentText ?? this.accentText,
      userBubble: userBubble ?? this.userBubble,
      border: border ?? this.border,
      riskLow: riskLow ?? this.riskLow,
      riskMedium: riskMedium ?? this.riskMedium,
      riskHigh: riskHigh ?? this.riskHigh,
      shopee: shopee ?? this.shopee,
      tokopedia: tokopedia ?? this.tokopedia,
      tiktokShop: tiktokShop ?? this.tiktokShop,
      seriesTotal: seriesTotal ?? this.seriesTotal,
      forecast: forecast ?? this.forecast,
    );
  }

  @override
  IkataraColors lerp(ThemeExtension<IkataraColors>? other, double t) {
    if (other is! IkataraColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return IkataraColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      secondary: l(secondary, other.secondary),
      accentText: l(accentText, other.accentText),
      userBubble: l(userBubble, other.userBubble),
      border: l(border, other.border),
      riskLow: l(riskLow, other.riskLow),
      riskMedium: l(riskMedium, other.riskMedium),
      riskHigh: l(riskHigh, other.riskHigh),
      shopee: l(shopee, other.shopee),
      tokopedia: l(tokopedia, other.tokopedia),
      tiktokShop: l(tiktokShop, other.tiktokShop),
      seriesTotal: l(seriesTotal, other.seriesTotal),
      forecast: l(forecast, other.forecast),
    );
  }

  List<Color> get _all => [
    bg,
    surface,
    surfaceMuted,
    textPrimary,
    textSecondary,
    primary,
    onPrimary,
    secondary,
    accentText,
    userBubble,
    border,
    riskLow,
    riskMedium,
    riskHigh,
    shopee,
    tokopedia,
    tiktokShop,
    seriesTotal,
    forecast,
  ];

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! IkataraColors) return false;
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}

/// Gradasi brand dari logo. HANYA untuk logo, ikon agen, teks sapaan, splash
/// (AGENTS.md §11.2 butir 1). Jangan dipakai untuk tombol atau status.
class BrandGradient {
  const BrandGradient._();

  static const sky = Color(0xFF46A4E8);
  static const indigo = Color(0xFF4E48DC);
  static const orange = Color(0xFFEE762F);

  static const linear = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [sky, indigo, orange],
    stops: [0, 0.55, 1],
  );

  /// Gradasi untuk TEKS (sapaan). Di mode terang memakai warna yang lebih
  /// gelap supaya tiap titik gradasi tetap ≥4,5:1 di atas latar terang.
  static LinearGradient forText(Brightness brightness) => brightness == Brightness.dark
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [sky, Color(0xFF9B93F5), Color(0xFFF59A5C)],
          stops: [0, 0.55, 1],
        )
      : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B67E3), indigo, Color(0xFFA84B14)],
          stops: [0, 0.55, 1],
        );
}

/// Layar Masuk/Daftar bergaya "soft 3D": latar bergradasi lembut, elemen
/// timbul (kotak logo, isian, tombol) dengan bayangan + kilau. Semua warna
/// diturunkan dari [IkataraColors] sehingga ikut mode terang & gelap.
class AuthPalette {
  AuthPalette(this.c);

  final IkataraColors c;

  bool get _dark => c.isDark;

  LinearGradient get background => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    // Terang: 70% menuju surfaceMuted, supaya tautan `primary` tetap ≥4,5:1.
    colors: _dark ? [c.surface, c.bg] : [c.bg, Color.lerp(c.bg, c.surfaceMuted, 0.7)!],
  );

  /// Permukaan elemen timbul.
  Color get raised => _dark ? c.surfaceMuted : c.bg;
  LinearGradient get raisedGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: _dark ? [c.userBubble, c.surface] : [c.surface, c.surfaceMuted],
  );

  /// Garis tepi tipis yang menangkap cahaya.
  Color get rim => _dark ? c.textPrimary.withValues(alpha: 0.10) : c.surface;

  List<BoxShadow> get raisedShadow => [
    BoxShadow(
      color: _dark ? c.bg.withValues(alpha: 0.9) : c.primary.withValues(alpha: 0.20),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: _dark ? c.primary.withValues(alpha: 0.06) : c.surface,
      blurRadius: 10,
      offset: const Offset(-3, -4),
    ),
  ];

  /// Tombol utama: biru → violet (token `primary` → `secondary`), BUKAN
  /// gradasi brand yang khusus untuk logo (AGENTS.md §11.2 butir 1).
  LinearGradient get button => LinearGradient(colors: [c.primary, c.secondary]);
  List<BoxShadow> get buttonShadow => [
    BoxShadow(color: c.primary.withValues(alpha: _dark ? 0.25 : 0.40), blurRadius: 20, offset: const Offset(0, 8)),
  ];

  /// Bentuk lengkung di sudut latar: lengkungan biru dengan cakram lembut di atasnya.
  LinearGradient get arc => LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [c.primary.withValues(alpha: _dark ? 0.10 : 0.15), c.primary.withValues(alpha: _dark ? 0.55 : 0.85)],
  );
  LinearGradient get orb => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [c.primary.withValues(alpha: _dark ? 0.10 : 0.12), c.primary.withValues(alpha: _dark ? 0.28 : 0.34)],
  );
}

/// Lapisan gelap di belakang dialog/sheet Forui (`FColors.barrier`).
class BarrierColors {
  const BarrierColors._();

  static const light = Color(0x33000000);
  static const dark = Color(0x7A000000);
}

/// Radius sudut (sistem desain v3): satu skala untuk semua layar.
/// * [s] — badge kotak, sel kecil, segmen.
/// * [m] — kartu, tombol, input.
/// * [l] — dialog, sheet bawah.
/// * [pill] — chip, badge risiko, input chat.
class AppRadius {
  const AppRadius._();
  static const double s = 10;
  static const double m = 14;
  static const double l = 20;

  /// Kotak logo layar Masuk/Daftar.
  static const double xl = 32;
  static const double pill = 100;
}

/// Skala jarak (kelipatan 4dp). Pakai ini untuk padding & gap baru supaya
/// ritme antar layar sama.
class AppSpacing {
  const AppSpacing._();
  static const double xxs = 4;
  static const double xs = 8;
  static const double s = 12;
  static const double m = 16;
  static const double l = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// Padding tepi layar.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: m);
}

/// Transisi antarhalaman Ikatara: halaman baru masuk sedikit dari kanan
/// sambil memudar, halaman lama bergeser sedikit ke kiri; kembali = kebalikannya.
///
/// Dipakai menggantikan transisi bawaan Android Flutter (fade-forwards /
/// predictive back) yang memotret halaman selama animasi: di beberapa HP
/// (mis. Xiaomi) transisi itu tampil sebagai pergantian mendadak/berkedip.
/// Transisi ini hanya memakai Slide + Fade biasa (tanpa snapshot).
class IkPageTransitionsBuilder extends PageTransitionsBuilder {
  const IkPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _IkPageTransition(animation: animation, secondaryAnimation: secondaryAnimation, child: child);
}

/// Kurva dibedakan per arah supaya keduanya mendarat halus:
/// * masuk  (0→1): `easeOutCubic` — cepat lalu melambat di akhir;
/// * keluar (1→0): `easeInCubic` — dibalik waktunya juga cepat di awal lalu
///   melambat, jadi halaman tidak "berhenti mendadak" saat tombol kembali.
/// Pudar saat keluar berjalan sepanjang animasi (bukan hanya 30% terakhir).
class _IkPageTransition extends StatefulWidget {
  const _IkPageTransition({required this.animation, required this.secondaryAnimation, required this.child});

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  State<_IkPageTransition> createState() => _IkPageTransitionState();
}

class _IkPageTransitionState extends State<_IkPageTransition> {
  static final _inSlide = Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero);
  static final _outSlide = Tween<Offset>(begin: Offset.zero, end: const Offset(-0.04, 0));

  late CurvedAnimation _move;
  late CurvedAnimation _fade;
  late CurvedAnimation _under;

  void _init() {
    _move = CurvedAnimation(parent: widget.animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    _fade = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0, 0.7, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    );
    _under = CurvedAnimation(
      parent: widget.secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  void _disposeCurves() {
    _move.dispose();
    _fade.dispose();
    _under.dispose();
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(_IkPageTransition old) {
    super.didUpdateWidget(old);
    if (old.animation != widget.animation || old.secondaryAnimation != widget.secondaryAnimation) {
      _disposeCurves();
      _init();
    }
  }

  @override
  void dispose() {
    _disposeCurves();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _under.drive(_outSlide),
      child: SlideTransition(
        position: _move.drive(_inSlide),
        child: FadeTransition(opacity: _fade, child: widget.child),
      ),
    );
  }
}

extension IkataraThemeX on BuildContext {
  IkataraColors get ikatara => Theme.of(this).extension<IkataraColors>()!;
}

class AppTheme {
  const AppTheme._();

  static const fontFamily = 'PlusJakartaSans';

  /// Judul hero layar Masuk/Daftar (serif miring).
  static const displayFontFamily = 'PlayfairDisplay';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final c = brightness == Brightness.dark ? IkataraColors.dark : IkataraColors.light;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.secondary,
      onSecondary: c.onPrimary,
      tertiary: c.accentText,
      onTertiary: c.onPrimary,
      error: c.riskHigh,
      onError: c.onPrimary,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceMuted,
      surfaceContainerHighest: c.surfaceMuted,
      outline: c.border,
      outlineVariant: c.border,
    );

    // Semua teks min. 14sp (AGENTS.md §11.1 butir 12).
    // Hierarki v3: judul sedikit dirapatkan (letterSpacing negatif) supaya
    // tegas tanpa membesar; isi diberi tinggi baris lega untuk dibaca.
    final textTheme = TextTheme(
      displaySmall: TextStyle(fontSize: 32, fontWeight: FontWeight.w300, color: c.textPrimary, height: 1.2),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: c.textPrimary,
        height: 1.25,
        letterSpacing: -0.4,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: c.textPrimary,
        height: 1.3,
        letterSpacing: -0.3,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: c.textPrimary,
        height: 1.35,
        letterSpacing: -0.1,
      ),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary, height: 1.4),
      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: c.textPrimary, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: c.textPrimary, height: 1.5),
      bodySmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: c.textSecondary, height: 1.45),
      labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      labelMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      labelSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    );

    // Tombol: sudut membulat sedang (bukan kapsul) supaya konsisten dengan
    // kartu & input. Chip dan badge tetap kapsul.
    const pill = StadiumBorder();
    const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.m)));
    const buttonSize = Size(48, 48); // target sentuh min. 48dp
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // Aplikasi hanya untuk Android (AGENTS.md); platform lain memakai bawaan.
          TargetPlatform.android: IkPageTransitionsBuilder(),
        },
      ),
      textTheme: textTheme,
      extensions: [c],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(fontFamily: fontFamily),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: c.bg, surfaceTintColor: Colors.transparent),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          side: BorderSide(color: c.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          elevation: 0,
          textStyle: textTheme.labelLarge?.copyWith(fontFamily: fontFamily),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          backgroundColor: c.surface,
          side: BorderSide(color: c.border, width: 1),
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge?.copyWith(fontFamily: fontFamily),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: textTheme.labelMedium?.copyWith(fontFamily: fontFamily),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: c.textPrimary, minimumSize: buttonSize),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.tint(c.primary),
        checkmarkColor: c.primary,
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(color: s.contains(WidgetState.selected) ? c.primary : c.border, width: s.contains(WidgetState.selected) ? 1.5 : 1),
        ),
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.textPrimary, fontFamily: fontFamily),
        shape: pill,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        minVerticalPadding: 12,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.m))),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surfaceMuted,
        circularTrackColor: c.surfaceMuted,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: TextStyle(fontSize: 16, color: c.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: c.riskHigh),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          borderSide: BorderSide(color: c.riskHigh, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.l))),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.l))),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.textPrimary,
        contentTextStyle: TextStyle(fontSize: 14, color: c.bg, fontFamily: fontFamily),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.s))),
      ),
    );
  }
}
