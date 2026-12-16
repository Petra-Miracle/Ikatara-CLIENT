/// Path rute aplikasi (satu tempat supaya drawer & router konsisten).
class AppRoutes {
  const AppRoutes._();

  static const chat = '/';
  static const dashboard = '/ringkasan';
  static const approvals = '/persetujuan';
  static const production = '/rencana-produksi';
  static const storeRules = '/aturan-toko';
  static const activityLog = '/riwayat';
  static const stores = '/toko';
  static const listingDrafts = '/draf-produk';
  static const imports = '/impor';
  static const settings = '/pengaturan';
  static const help = '/bantuan';
  static const login = '/masuk';
  static const forgotPassword = '/masuk/lupa-sandi';

  /// Pengguna baru setelah daftar: toko simulasi yang dibuatkan + langkah berikutnya.
  static const onboarding = '/hubungkan-toko';

  /// Layar tunggu saat sesi tersimpan sedang dibaca.
  static const splash = '/mulai';

  /// Galeri kartu (hanya mode debug).
  static const cardGallery = '/galeri-kartu';
}
