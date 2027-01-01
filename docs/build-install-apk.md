# Build & Install APK Ikatara ke HP Android

Panduan memasang versi terbaru aplikasi Ikatara ke HP Android yang tersambung lewat kabel USB.
Semua perintah dijalankan di **PowerShell**, dari folder `D:\Ikatara-CLIENT`.

> Ringkas (kalau semua sudah siap):
>
> ```powershell
> cd D:\Ikatara-CLIENT
> git pull
> flutter pub get
> flutter build apk --release --dart-define=API_BASE_URL=https://ikatara-backend.vercel.app
> adb devices
> adb install -r build\app\outputs\flutter-apk\app-release.apk
> adb shell monkey -p com.ikatara.ikatara -c android.intent.category.LAUNCHER 1
> ```

---

## 1. Persiapan (sekali saja)

| Kebutuhan                            | Cek dengan            | Catatan                                                                            |
| ------------------------------------ | --------------------- | ---------------------------------------------------------------------------------- |
| Flutter **3.44.0** (Dart 3.12) | `flutter --version` | Forui 0.25.0 butuh Flutter 3.44. Jangan upgrade Flutter tanpa cek versi Forui.     |
| Android SDK + `adb`                | `adb version`       | `adb` ada di `<Android SDK>\platform-tools`; tambahkan ke `PATH` bila belum. |
| Lingkungan Flutter sehat             | `flutter doctor`    | Bagian **Android toolchain** harus centang hijau.                            |

### Siapkan HP

1. Buka **Pengaturan → Tentang ponsel → Informasi perangkat lunak**, ketuk **Nomor versi** 7 kali sampai muncul "Mode pengembang aktif".
2. Buka **Pengaturan → Opsi pengembang**, aktifkan **Debugging USB**.
3. Sambungkan HP ke komputer dengan kabel USB (pakai kabel data, bukan kabel isi daya saja).
4. Di HP muncul dialog **"Izinkan debugging USB?"** → centang *Selalu izinkan dari komputer ini* → **Izinkan**.

## 2. Ambil kode terbaru

```powershell
cd D:\Ikatara-CLIENT
git pull
flutter pub get
```

## 3. (Disarankan) Pastikan kode sehat sebelum build

```powershell
flutter analyze
flutter test
```

Keduanya harus bersih (`No issues found!` dan `All tests passed!`). Kalau gagal, perbaiki dulu; jangan memasang build yang rusak.

## 4. Build APK release

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://ikatara-backend.vercel.app
```

- `API_BASE_URL` = alamat backend. Untuk demo/produksi pakai URL Vercel di atas.
  Untuk mencoba backend lokal dari HP, ganti dengan IP komputer di jaringan yang sama, mis. `http://192.168.1.10:3000`.
- Build pertama bisa 3–5 menit. Hasilnya: `build\app\outputs\flutter-apk\app-release.apk` (±60 MB).
- **Tidak ada secret di APK.** Kunci Gemini dan lainnya hanya di backend.

## 5. Pastikan HP terdeteksi

```powershell
adb devices
```

Contoh hasil yang benar:

```
List of devices attached
R9CW5034N7A     device
```

| Status           | Artinya                        | Solusi                                                                                                     |
| ---------------- | ------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| `device`       | Siap                           | Lanjut ke langkah 6                                                                                        |
| `unauthorized` | Izin debugging belum diberikan | Buka kunci HP, ketuk **Izinkan** di dialog debugging USB                                             |
| (kosong)         | HP tidak terbaca               | Ganti kabel/port USB, pastikan Debugging USB aktif, jalankan `adb kill-server` lalu `adb devices` lagi |

## 6. Pasang (update) ke HP

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

- `-r` = **update** tanpa menghapus data aplikasi (login tetap tersimpan).
- Berhasil bila muncul `Success`.
- Kalau ada lebih dari satu HP/emulator tersambung, sebut nomor seri dari `adb devices`:

  ```powershell
  adb -s R9CW5034N7A install -r build\app\outputs\flutter-apk\app-release.apk
  ```

## 7. Buka aplikasi

Ketuk ikon **Ikatara** di HP, atau dari komputer:

```powershell
adb shell monkey -p com.ikatara.ikatara -c android.intent.category.LAUNCHER 1
```

Login dengan akun demo (lihat README bagian *Demo credentials*).

## 8. Cek cepat setelah update

1. Layar chat terbuka, sapaan + kartu saran tampil.
2. Ketik `/ikatara` → kartu omzet tampil dengan grafik omzet harian dan porsi per marketplace.
3. Buka ☰ → **Ringkasan** → grafik omzet per bulan & produk terlaris.
4. Tanya "Lagi tren apa?" → kartu tren dengan sumber + tanggal cek.
5. Buka ☰ → **Pengaturan** → ganti tema Terang/Gelap, tampilan tetap rapi.

> **Catatan:** grafik baru (omzet harian/bulanan, garis perkiraan stok, riwayat skor tren)
> butuh backend versi terbaru yang sudah **dideploy ke Vercel**. Kalau backend produksi
> masih versi lama, kartu tetap tampil normal, hanya tanpa grafik yang datanya belum ada.

---

## Masalah umum

| Pesan / gejala                                                       | Penyebab                                                                                                  | Solusi                                                                                                              |
| -------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` / *signatures do not match* | APK lama di HP ditandatangani kunci lain (mis. dibuild di komputer lain atau diunduh dari GitHub Release) | Hapus dulu: `adb uninstall com.ikatara.ikatara`, lalu ulangi langkah 6. **Data login di HP ikut terhapus.** |
| `INSTALL_FAILED_INSUFFICIENT_STORAGE`                              | Memori HP penuh                                                                                           | Kosongkan ruang ±200 MB, ulangi                                                                                    |
| `INSTALL_FAILED_VERSION_DOWNGRADE`                                 | Versi di HP lebih baru dari APK                                                                           | `adb install -r -d build\app\outputs\flutter-apk\app-release.apk`                                                 |
| Di HP muncul *Diblokir oleh Play Protect*                          | APK di luar Play Store                                                                                    | Ketuk **Detail lainnya → Tetap instal**                                                                      |
| Aplikasi terbuka tapi "Sedang offline" / gagal memuat                | `API_BASE_URL` salah atau backend sedang tidur                                                          | Cek `https://ikatara-backend.vercel.app/health` di browser HP; build ulang dengan URL yang benar                  |
| Build gagal setelah `git pull`                                     | Paket berubah                                                                                             | `flutter clean`, `flutter pub get`, lalu build lagi                                                             |

### Build gagal: `PKIX path building failed`

Antivirus (mis. AVG Web Shield) memindai HTTPS memakai sertifikatnya sendiri. Windows mempercayainya, Java tidak, jadi Gradle gagal mengunduh paket baru. Matikan **pemindaian HTTPS** di antivirus selama build pertama, lalu nyalakan lagi. Setelah paket terunduh, build berikutnya tidak terganggu. Jangan mematikan verifikasi sertifikat di Gradle.

### Mengaktifkan "Masuk dengan Google" (opsional)

Tanpa langkah ini aplikasi tetap jalan; tombol Google hanya tidak ditampilkan.

1. Di [Google Cloud Console](https://console.cloud.google.com/) buat proyek, lalu isi **OAuth consent screen**.
2. **Credentials → Create credentials → OAuth client ID → Web application**. Salin Client ID-nya. Client secret tidak dipakai.
3. Buat satu lagi bertipe **Android**: package `com.ikatara.ikatara` dan SHA-1 kunci penanda tangan APK. Untuk kunci debug komputer ini:

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool" -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android
   ```

   Setiap kunci berbeda (komputer lain, keystore rilis) butuh client Android sendiri.
4. Di backend isi env `GOOGLE_CLIENT_ID` dengan Client ID **Web** tadi, lalu deploy ulang.
5. Build dengan tambahan `--dart-define=GOOGLE_SERVER_CLIENT_ID=<Client ID Web yang sama>`.

### Mengaktifkan "Masuk dengan Facebook" (opsional)

Tanpa langkah ini aplikasi tetap jalan; tombol Facebook hanya tidak ditampilkan.

1. Di [Meta for Developers](https://developers.facebook.com/apps/) buat aplikasi bertipe **Consumer**, lalu tambahkan produk **Facebook Login**.
2. **App settings → Basic**: salin **App ID** dan **App Secret**, isi **Privacy Policy URL**. **App settings → Advanced → Security**: salin **Client token**.
3. **Facebook Login → Settings / Quickstart Android**: package `com.ikatara.ikatara`, class `com.ikatara.ikatara.MainActivity`, dan **key hash** kunci penanda tangan APK. Untuk kunci debug komputer ini (butuh OpenSSL, mis. dari Git for Windows):

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool" -exportcert -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android | & "C:\Program Files\Git\usr\bin\openssl.exe" sha1 -binary | & "C:\Program Files\Git\usr\bin\openssl.exe" base64
   ```

4. Izin `email` dan `public_profile` cukup akses standar. Selama aplikasi Meta masih **Development**, hanya akun yang ditambahkan di **App roles** yang bisa masuk; ubah ke **Live** untuk semua orang.
5. Di backend isi env `FACEBOOK_APP_ID` dan `FACEBOOK_APP_SECRET`, lalu deploy ulang. **App Secret hanya di backend**, jangan pernah di APK.
6. Build dengan tambahan `--dart-define=FACEBOOK_APP_ID=<App ID> --dart-define=FACEBOOK_CLIENT_TOKEN=<Client token>`. Keduanya bukan rahasia (memang ikut di APK).

### Tentang tanda tangan APK

Saat ini build release memakai **kunci debug** komputer yang membangunnya
(`signingConfig = signingConfigs.getByName("debug")` di `android/app/build.gradle.kts`).
Artinya APK dari komputer berbeda tidak bisa saling meng-update tanpa uninstall.
Untuk rilis GitHub `v1.0.0`, siapkan keystore rilis sendiri (`.jks` + `key.properties`),
dan **jangan commit** kedua file itu (AGENTS.md §12).
