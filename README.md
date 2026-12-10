# Ikatera

**Asisten toko berbasis chat untuk pengrajin & UMKM NTT yang berjualan di beberapa marketplace sekaligus** (Shopee, Tokopedia, TikTok Shop). Dari satu percakapan, penjual bisa melihat omzet, produk terlaris, menerima pesanan masuk, mendapat saran produk yang sedang tren, dan menyuruh agen bertindak, dengan **keputusan tetap di tangan penjual**.

> 🔗 **Kode backend & agen AI:** [Ikatara-BACKEND](https://github.com/Petra-Miracle/Ikatara-BACKEND)
>
> 📦 **APK:** GitHub Releases repositori ini _(belum dirilis)_ · 🌐 **Backend:** https://ikatara-backend.vercel.app (Vercel)
>
> ⚠️ **Semua data di aplikasi ini sintetis.** Tidak ada nama, nomor HP, atau alamat asli.

Dibuat untuk Tech League 2026 (GDGoC IPB), cabang Software Development. Nama repositori tetap `Ikatara-CLIENT`; nama produk **Ikatera**.

## 1. Header

- Status: **Fase UI.** Room chat, side drawer, tema v2, dan semua kartu agen sudah jadi, memakai **data contoh** (`lib/features/chat/data/fixtures.dart`). Integrasi API menyusul setelah endpoint backend siap; saat ini aplikasi hanya memanggil `GET /health`.
- Screenshot: _ditambahkan setelah integrasi API._

## 2. Fitur utama

1. **Ringkasan omzet & produk terlaris** per marketplace atau gabungan, lewat chat atau perintah `/ikatera@shopee/TenunMamaRia`.
2. **Pesanan masuk real-time:** agen bertanya "Barangnya ada?" (Ada / Habis / Ada sebagian), lalu menyusun rencana yang menunggu persetujuan.
3. **Tren pasar & draf produk baru**, selalu dengan sumber + tanggal data.
4. **Agen proaktif:** peringatan batas kirim, penjualan turun/naik, stok menipis.
5. **Prediksi stok habis + rencana produksi** (berlabel "Perkiraan" + dasar hitungan).
6. **Aturan toko & tingkat otonomi:** aksi otomatis selalu dilaporkan; aksi berisiko tinggi selalu konfirmasi ganda.

Antarmuka: room chat layar penuh tanpa bottom navigation; menu lain di side drawer (☰). Mode terang & gelap, teks min. 14sp, target sentuh min. 48dp, kontras WCAG AA (dites).

## 3. Tech stack

| Komponen | Versi |
|---|---|
| Flutter / Dart | 3.44.0 / 3.12.0 |
| flutter_riverpod | 3.5.0 |
| go_router | 18.2.0 |
| dio | 5.11.1 |
| lucide_icons_flutter | 4.0.5 |
| intl | 0.20.2 |
| flutter_lints | 6.0.0 |
| Target | Android (Material 3) |

Tech stack backend ada di README [Ikatara-BACKEND](https://github.com/Petra-Miracle/Ikatara-BACKEND).

## 4. Prasyarat sistem

- Windows 10/11 (PowerShell), Flutter 3.44.0 (stable), Android SDK
- HP Android atau emulator
- Backend Ikatera berjalan (lokal atau produksi); opsional selama Fase UI

## 5. Environment variables

Aplikasi **tidak menyimpan secret apa pun** (API key Gemini hanya ada di backend). Konfigurasi hanya lewat `--dart-define`:

| Nama | Contoh | Keterangan |
|---|---|---|
| `API_BASE_URL` | `http://10.0.2.2:3000` | Alamat backend (`10.0.2.2` = localhost dari emulator Android) |

## 6. Menjalankan secara lokal

```powershell
cd D:\Ikatara-CLIENT
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
flutter analyze
flutter test
```

Build rilis:
```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://ikatara-backend.vercel.app
```

## 7. Contoh penggunaan

1. Buka aplikasi: agen menyapa dengan 3 peringatan (batas kirim, stok menipis, penjualan turun).
2. Ketuk **"Omzet bulan ini"** atau ketik `/ikatera@shopee/TenunMamaRia` → kartu omzet.
3. Ketuk **"+" → Picu pesanan simulasi** → jawab **Ada** → kartu persetujuan → **Setujui**.
4. Ketik "Lagi tren apa?" → kartu tren → **Buatkan draf produk**.
5. Mode debug: drawer → **Galeri kartu** untuk melihat semua kartu (terang/gelap, offline).

### Mode Simulasi & Mode Impor
- **Mode simulasi:** integrasi marketplace memakai **simulator** di backend dengan adapter yang siap dihubungkan ke API resmi (Shopee Open Platform, TikTok Shop Partner Center) setelah persetujuan partner. Data simulasi diberi label **"Mode simulasi"**. Aplikasi ini **tidak** terhubung ke API resmi marketplace.
- **Mode impor:** penjual mengunggah laporan pesanan (CSV/XLSX) dari Seller Centre; datanya berlabel **"Data impor · tanggal"** dan hanya dipakai untuk analisis (aksi ke marketplace berupa saran manual).

## 8. Akun demo

| Email | Kata sandi |
|---|---|
| `mama.ria@ikatera.test` | `ikatera-demo-2026` |

Akun fiktif dari seed backend (toko TenunMamaRia di Shopee & Tokopedia, tenunmamaria di TikTok Shop). Layar masuk aktif setelah endpoint auth backend siap.

## 9. Lisensi & ucapan terima kasih

- Lisensi: [MIT](LICENSE). Kredit aset: [ASSETS_CREDITS.md](ASSETS_CREDITS.md).
- Deklarasi alat AI: kode dikembangkan dengan bantuan AI coding agent (Claude Code) mengikuti `AGENTS.md`; seluruh kode ditinjau tim. Logo dibuat dengan bantuan Gemini (dicatat di kredit aset). Fitur AI di aplikasi memakai Gemini API **melalui backend**.
- Seluruh kode dibangun selama lomba; tidak ada kode dari proyek lama. Kerangka awal Android dibuat dengan `flutter create`.
