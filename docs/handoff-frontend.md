# Handoff Frontend Ikatara

> Salin seluruh isi file ini sebagai prompt pertama ke AI coding agent kamu (Claude Code, Cursor, Gemini CLI, dll.), atau baca sendiri sebelum mulai.

---

## Peranmu

Kamu sekarang memegang **frontend Flutter** Ikatara di `D:\Ikatara-CLIENT` (atau lokasi clone kamu). Backend (`Ikatara-BACKEND`) tetap dipegang pemilik backend. **Jangan mengubah kode backend.** Kalau butuh endpoint atau field baru, minta ke pemilik backend (lihat bagian "Kerja sama dengan backend").

Sebelum menulis kode apa pun, **baca `AGENTS.md` di root repo sampai habis.** Itu aturan wajib proyek. Kalau permintaan bertentangan dengan `AGENTS.md`, berhenti dan tanyakan dulu.

---

## Gambaran singkat aplikasi

Ikatara adalah asisten agen AI berbasis chat untuk penjual UMKM di Shopee, Tokopedia, dan TikTok Shop. Layar utama adalah room chat layar penuh; jawaban agen berupa teks singkat + **kartu** (omzet, produk terlaris, pesanan, pertanyaan stok, tren, draf produk, persetujuan, prediksi stok, dll.). Menu lain ada di side drawer (☰).

Data marketplace memakai **simulator** di backend. Semua data demo sintetis.

---

## Setup

| Kebutuhan | Versi |
|---|---|
| Flutter | 3.44.0 |
| Android | HP fisik dengan Debugging USB aktif |

```powershell
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=https://ikatara-backend.vercel.app
```

- Akun demo: `mama.ria@ikatera.test` / `ikatera-demo-2026`.
- Panduan build dan pasang APK ke HP: [docs/build-install-apk.md](build-install-apk.md).
- `API_BASE_URL` **wajib** lewat `--dart-define`. Tidak boleh ada secret apa pun di kode Flutter atau APK.

---

## Stack & versi yang dipin

| Paket | Versi | Dipakai untuk |
|---|---|---|
| flutter_riverpod | 3.5.0 | State |
| go_router | 18.2.0 | Routing |
| dio | 5.11.1 | HTTP |
| forui | 0.25.0 | Komponen UI (tombol, dialog, sheet, tile, field, switch, badge, ikon `FLucideIcons`) |
| fl_chart | 1.3.2 | Grafik |
| speech_to_text | 7.5.0 | Tombol mikrofon di chat (ucapan jadi teks) |
| google_sign_in | 7.2.0 | Masuk dengan Google |
| intl | 0.20.2 | Format Rupiah, persen, tanggal (id_ID) |

Jangan menaikkan versi tanpa alasan kuat; Forui 0.25 dipilih karena cocok dengan Flutter 3.44. Sebelum memakai API library yang belum ada di kode, **cek dokumentasi resmi versi tersebut**.

---

## Peta kode

```
lib/
├── app/            router, config (timeout), theme + token warna (lib/app/theme*)
├── core/
│   ├── network/    ApiClient (dio), ApiException
│   ├── realtime/   SSE /events + fallback polling
│   ├── utils/      format (Rupiah, persen, bulan), json helper
│   └── widgets/    ik_ui.dart (IkButton, IkBadge, IkCard, IkDialog, showIkSheet, showIkToast),
│                   charts/ (6 grafik fl_chart + IkChartFrame), ApprovalCard, RiskBadge,
│                   AgentStepTimeline, data_badges, state_views (Empty/Error)
└── features/       activity_log, approvals, auth, chat, dashboard, help, imports,
                    listing_drafts, production, settings, store_rules, stores
```

- Tiap fitur: `data/` (model + repository), `application/` (controller Riverpod), `presentation/` (layar + widget).
- Kartu chat: `lib/features/chat/presentation/widgets/cards/`. `card_renderer.dart` memetakan `cardType` → widget. Kartu tak dikenal harus tampil sebagai teks biasa, tidak crash.
- `chart_adapters.dart` hanya mengubah data kartu jadi titik grafik. **Tidak boleh menghitung angka bisnis** (omzet, persen, prediksi). Semua angka datang dari backend.

---

## Aturan UI yang paling sering dilanggar

1. **Warna hanya lewat token tema** di `lib/app/theme*`. Tidak ada `Color(0x...)` / `Colors.xxx` di widget.
2. **Teks ≥14sp** (termasuk label grafik, chip, teks kecil di bawah input). **Target sentuh ≥48dp.** Kontras WCAG AA di mode terang dan gelap.
3. **Bahasa Indonesia sederhana dan singkat.** Pemilik produk sudah meminta teks dipangkas: hindari paragraf; pakai satu baris judul + satu baris keterangan. Istilah teknis tidak tampil ke penjual.
4. Badge risiko selalu **warna + ikon + label**. Chip marketplace: titik warna + teks, **tanpa logo marketplace**.
5. **Jangan menambah bentuk sparkle/bintang baru** di UI.
6. Pakai komponen Forui lewat pembungkus `ik_ui.dart`. Beberapa bagian sengaja tetap Material (input pill chat, toggle Masuk/Daftar, badge lonceng, AppBar, Drawer); alasannya ada di komentar kode, jangan diganti tanpa diskusi.
7. Label wajib tidak boleh dihapus walau sedang memangkas teks: "Mode simulasi", "Data impor · <tanggal>", "Perkiraan" + dasar hitungan, sumber + tanggal tren, "Dibuat dengan bantuan AI", "Otomatis sesuai aturanmu", konfirmasi ganda untuk aksi HIGH, dan teks "Ikatara bisa keliru…" di bawah input chat.

---

## Status saat ini

Sudah selesai di frontend:
- Migrasi komponen ke Forui + tema dari token `AGENTS.md`.
- 6 widget grafik fl_chart, dipasang di kartu omzet, produk terlaris, tren, prediksi, dan layar Ringkasan.
- Pemangkasan teks di seluruh aplikasi.
- **Penyederhanaan UI semua halaman** (17 Des 2026). Polanya ada di `lib/core/widgets/ik_layout.dart`: `IkGroup` + `IkRow` (daftar dalam satu kartu), `IkSectionHeader`, `IkSegmented`, `IkExpander` (rincian tertutup), `IkLimitedList` ("Lihat N lainnya"). Pakai pola ini untuk layar baru: satu angka/aksi utama per kartu, keterangan maks. satu baris, rincian dibuka bila perlu, "Mode simulasi" cukup sekali per layar.
- Daftar peringatan proaktif yang ringkas (maks. 3 baris + "Lihat N lainnya", kembar disembunyikan).
- **Semua tombol dan isian berfungsi** (17 Des 2026): mikrofon, masuk dengan Google, "Batalkan" aksi otomatis (chat + riwayat), "Ubah" angka usulan, jempol jawaban, pemilih toko di top bar, "Proses" pesanan baru, draf produk, sakelar peringatan, ubah aturan. Semuanya butuh backend versi yang sama (`docs/api.md`). Test: `test/buttons_test.dart`.
- Plugin native dibungkus provider supaya bisa dites: `speechInputProvider`, `googleAuthProvider`.
- Chat menunggu jawaban agen sampai 90 detik; status "Masih memproses…" setelah 10 detik; pesan "Asisten sedang sibuk" saat habis waktu.

**Penting:** beberapa perubahan backend yang dibutuhkan frontend **belum dideploy ke produksi** saat handoff ini ditulis (deret grafik harian/bulanan, garis prediksi, sparkline tren, jalur cepat chat, model cadangan). Sampai backend dideploy, grafik itu memang tidak muncul di APK. Itu bukan bug frontend; tanyakan status deploy ke pemilik backend sebelum mendebug.

---

## Pekerjaan berikutnya (urut prioritas)

1. **Halaman `/dev/components` (hanya build debug).** Galeri semua komponen bersama dan kartu chat dengan data contoh, mode terang & gelap, untuk cek visual cepat. Tidak boleh bisa diakses di build release.
2. **Test & dokumentasi.**
   - Pastikan widget test wajib `AGENTS.md` §14 ada dan lulus: `ApprovalCard`, `RiskBadge`, `StockQuestionCard`.
   - Rapikan README (9 bagian wajib di `AGENTS.md` §13.4, plus penjelasan Mode Simulasi & Mode Impor, link APK, link backend, pernyataan data sintetis).
   - Lengkapi `ASSETS_CREDITS.md` untuk semua aset gambar.
3. **Uji di HP setelah backend dideploy.** Jalankan smoke test `AGENTS.md` §14 dan skenario video §15. Cek semua grafik tampil, tidak ada teks terpotong di lebar 360dp, mode gelap terbaca.
4. **Rilis `v1.0.0`.** Buat keystore rilis sendiri (saat ini release ditandatangani kunci debug, jadi APK dari komputer lain tidak bisa meng-update aplikasi yang sudah terpasang). File `.jks` dan `key.properties` **tidak boleh di-commit**.

Kerjakan satu item per sesi/PR.

---

## Kerja sama dengan backend

- **Kontrak API satu-satunya:** `docs/api.md` di repo `Ikatara-BACKEND`. Selalu baca versi terbarunya sebelum mengubah repository/model di `lib/features/*/data/`.
- Butuh field atau endpoint baru? Tulis permintaan ke pemilik backend berisi: endpoint, field yang dibutuhkan + contoh JSON, dan untuk layar apa. Urutannya selalu **backend → `docs/api.md` → frontend**.
- Jangan menghitung angka di Flutter untuk menutupi data yang belum ada dari backend. Tampilkan status kosong (`EmptyState`) sampai datanya tersedia.
- Error backend berbentuk `{ "success": false, "error": { "code", "message" } }`; tampilkan `message` yang ramah, jangan kode atau stack trace.

---

## Cara kerja & Git

- Repo `D:\Ikatara-CLIENT` saja. Jangan membuat/mengubah file di luar repo.
- Branch: `feat/<nama>` dari `dev`/`main`, Conventional Commits, PR dicek 1 anggota.
- Sebelum commit: `flutter analyze` bersih dan `flutter test` lulus semua. Jangan menjalankan `dart format` ke seluruh folder (membuat diff besar); format hanya file yang kamu ubah.
- Setiap perubahan UI: cek di HP fisik atau minimal screenshot di lebar 360dp, mode terang dan gelap.
- **Pembekuan kode: 6 Januari 2027, 23.59 WIB.** Setelah itu hanya perbaikan kecil.

---

## Definition of Done (per tugas)

- [ ] Mengikuti `AGENTS.md` (warna token, ≥14sp, ≥48dp, label wajib tetap ada)
- [ ] Tidak ada angka bisnis yang dihitung di Flutter
- [ ] Tidak ada secret atau data pribadi asli
- [ ] `flutter analyze` bersih, `flutter test` lulus, test baru untuk perilaku baru
- [ ] Dicek di HP / screenshot terang & gelap
- [ ] Ringkasan perubahan ditulis di deskripsi PR
