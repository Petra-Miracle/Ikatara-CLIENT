/// Konfigurasi aplikasi dari `--dart-define`.
///
/// Tidak ada secret di sini: APK bisa dibongkar siapa pun.
/// API key Gemini hanya ada di backend.
class AppConfig {
  const AppConfig._();

  /// Contoh: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get hasApiBaseUrl => apiBaseUrl.isNotEmpty;

  /// Client ID Google tipe "Web application" (bukan secret), sama dengan
  /// `GOOGLE_CLIENT_ID` di backend. Kosong = tombol Google tidak ditampilkan.
  static const String googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// App ID Facebook (bukan secret). Build juga butuh `FACEBOOK_CLIENT_TOKEN`
  /// (dibaca Gradle untuk AndroidManifest). Kosong = tombol Facebook tidak ditampilkan.
  static const String facebookAppId = String.fromEnvironment('FACEBOOK_APP_ID');

  /// Batas waktu request agar koneksi lemah tidak menggantung selamanya.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Khusus `POST /chat`: agen bisa butuh beberapa panggilan AI (plus model
  /// cadangan di server), jadi ditunggu lebih lama daripada request biasa.
  static const Duration agentReceiveTimeout = Duration(seconds: 90);

  /// Interval polling status tugas agen (aturan: 2–3 detik).
  static const Duration agentPollInterval = Duration(milliseconds: 2500);
}
