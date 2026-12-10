# Ikatera v2: Dokumen Pengembangan Ulang Sistem

> **Status:** dokumen ini menggantikan `03-aturan-pengembangan-agent.md` dan konsep marketplace sebelumnya.
> **Cara pakai:** file ini ada di root **kedua** folder (`D:\Ikatara-CLIENT` dan `D:\Ikatara-BACKEND`) dengan nama `AGENTS.md` (salin juga sebagai `CLAUDE.md` / `.cursorrules` / `GEMINI.md` bila AI coding agent membutuhkannya). Kedua salinan harus **identik**. Semua AI agent dan anggota tim **wajib** mengikuti aturan ini. Kalau ada yang bertentangan dengan permintaan, **tanyakan dulu ke manusia**.
> **Nama produk:** "Ikatera" (perintah `/ikatera`). Nama folder/repo tetap `Ikatara-CLIENT` dan `Ikatara-BACKEND`.

---

## 0. Lokasi Kerja (WAJIB)

| Bagian                               | Folder kerja           |
| ------------------------------------ | ---------------------- |
| **Frontend** (Flutter)         | `D:\Ikatara-CLIENT`  |
| **Backend** (Express + Prisma) | `D:\Ikatara-BACKEND` |

1. Frontend **hanya** di `D:\Ikatara-CLIENT`, backend **hanya** di `D:\Ikatara-BACKEND`.
2. **Jangan** membuat, mengubah, atau menghapus file di luar kedua folder ini.
3. **Jangan** mencampur kode: tidak ada Dart di backend, tidak ada Node.js di client.
4. Pastikan terminal berada di folder yang benar sebelum menjalankan `flutter`, `npm`, `npx prisma`, atau `git`.
5. Tugas yang menyentuh keduanya: kerjakan **backend dulu**, perbarui `docs/api.md`, lalu frontend.
6. Kedua folder adalah **repositori Git terpisah**, masing-masing punya `AGENTS.md`, `README.md`, `.gitignore`, dan `LICENSE`.
7. Lingkungan pengembangan **Windows** (PowerShell). Hindari perintah khusus Linux/macOS tanpa alternatifnya.

---

## 1. Konsep Produk

### 1.1 Ringkasan

**Ikatera** adalah **asisten agen AI berbasis chat** untuk pengrajin dan penjual UMKM yang berjualan di **beberapa marketplace sekaligus** (Shopee, Tokopedia, TikTok Shop). Dari satu percakapan, penjual bisa:

1. Melihat **omzet** per bulan dan per penjualan, per marketplace maupun gabungan.
2. Melihat **produk terlaris** di tiap marketplace.
3. Menerima **pesanan masuk secara real-time**. Agen **bertanya ke penjual apakah stoknya ada**, lalu menindaklanjuti (terima pesanan, update stok).
4. Mendapat **saran produk yang sedang tren (hype)** beserta alasannya, lalu agen bisa **menyiapkan draf produk baru** untuk dipasang di marketplace.
5. **Disapa duluan oleh agen (proaktif):** peringatan batas waktu kirim, penjualan turun/naik tidak wajar, dan stok menipis, tanpa harus bertanya.
6. **Prediksi stok habis + rencana produksi:** agen memperkirakan kapan stok habis dan menghitung mundur kapan pengrajin harus mulai membuat barang (mis. tenun butuh 3 minggu).
7. **Aturan toko & tingkat otonomi:** penjual menetapkan aturan yang wajib dipatuhi agen dan memilih seberapa banyak aksi yang boleh dijalankan otomatis.

### 1.2 Pengguna utama

Pengrajin/penjual UMKM (fokus awal: pengrajin NTT) yang punya toko di 2–3 marketplace, literasi digital rendah–menengah, dan kewalahan membuka banyak Seller Centre.

### 1.3 Positioning

> *"Ikatera adalah asisten toko yang bisa diajak ngobrol: satu tempat untuk semua toko marketplace kamu. Dia memantau pesanan, menghitung omzet, membaca tren pasar, dan mengerjakan tugasnya, dengan keputusan tetap di tanganmu."*

### 1.4 Kenapa ini bukan sekadar chatbot (WAJIB dipenuhi, sesuai guideline lomba)

| Kriteria lomba             | Cara Ikatera memenuhinya                                                                                                                                              |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Bukan sekadar respons teks | Setiap jawaban berasal dari **data toko** lewat tool, dan banyak alur berakhir dengan **aksi**: update stok, terima pesanan, buat draf produk, ubah harga |
| Tool calling               | Agen memanggil adapter marketplace, query database, dan service perhitungan omzet                                                                                     |
| Pemecahan tugas            | Perintah seperti *"siapkan tokoku untuk tren bulan ini"* dipecah jadi: cek tren → cek produk yang sudah ada → cek stok → susun draf → minta persetujuan         |
| Human-in-the-loop          | Semua aksi yang mengubah toko di marketplace **wajib disetujui** penjual lewat kartu persetujuan (kecuali aksi MEDIUM yang diizinkan aturan toko, lihat Alur 7) |

### 1.5 Kenapa butuh sistem ini, bukan AI biasa (ChatGPT/Gemini)

AI biasa **tidak punya akses** ke data toko, **tidak bisa memantau** pesanan masuk, **lupa** setelah chat ditutup, dan **tidak bisa bertindak** di marketplace. Ikatera terhubung ke semua toko, menyimpan riwayat, memantau terus-menerus, dan mengeksekusi aksi.

---

## 2. Strategi Akses Data Marketplace (PENTING, dibaca sebelum coding)

### 2.1 Kenyataan

- API resmi Shopee (Shopee Open Platform) dan Tokopedia/TikTok Shop (TikTok Shop Partner Center) **membutuhkan pendaftaran partner dan persetujuan**, dan Shopee bisa mensyaratkan volume pesanan atau tier penjual tertentu. Ini **tidak realistis** didapat selama periode lomba.
- API penjual hanya memberi data **toko sendiri**. Data **tren pasar** (produk yang sedang hype) **tidak tersedia** lewat API penjual.
- **Scraping marketplace dilarang** (ketentuan layanan marketplace + aturan lomba).

### 2.2 Solusi: Marketplace Simulator + Adapter Pattern

1. Backend punya **antarmuka adapter** yang sama untuk semua marketplace:
   ```ts
   interface MarketplaceAdapter {
     marketplace: "SHOPEE" | "TOKOPEDIA" | "TIKTOK_SHOP";
     getOrders(storeId: string, since?: Date): Promise<Order[]>;
     getProducts(storeId: string): Promise<Listing[]>;
     acceptOrder(storeId: string, orderId: string): Promise<void>;
     rejectOrder(storeId: string, orderId: string, reason: string): Promise<void>;
     updateStock(storeId: string, listingId: string, stock: number): Promise<void>;
     updatePrice(storeId: string, listingId: string, price: number): Promise<void>;
     createListing(storeId: string, draft: ListingDraft): Promise<Listing>;
   }
   ```
2. Implementasi untuk lomba: **`SimShopeeAdapter`, `SimTokopediaAdapter`, `SimTikTokShopAdapter`**, yang membaca dan menulis ke tabel simulasi di database Neon.
3. Implementasi asli (`ShopeeAdapter`, dst.) cukup berupa **file kerangka (stub)** + dokumentasi rencana integrasi, sebagai bukti arsitektur siap dihubungkan ke API resmi setelah lomba.
4. **Generator pesanan:** service yang membuat pesanan sintetis baru secara berkala (mis. tiap 2–5 menit saat `DEMO_MODE=true`) + endpoint `POST /demo/orders/simulate` untuk memicu pesanan saat merekam video atau live demo.
5. **Data tren pasar:** tabel `MarketTrend` diisi dari **observasi manual tim** (produk terlaris per kategori di tiap marketplace, dengan link sumber + tanggal cek) dan dilengkapi data sintetis. Agen **wajib menyebut sumber dan tanggal** saat menyampaikan tren.
6. Setiap layar dan jawaban yang memakai data simulasi memberi label kecil **"Mode simulasi"**. Hal ini juga ditulis di README, proposal, dan pitch deck.

### 2.3 Mode Impor Laporan (data toko asli, tanpa API)

1. Penjual mengunggah file laporan pesanan (CSV/XLSX) hasil ekspor dari Seller Centre masing-masing marketplace.
2. Backend punya **parser per marketplace** + **pemetaan kolom fleksibel** (kolom dicocokkan berdasarkan nama, dengan layar konfirmasi pemetaan bila ada kolom yang tidak dikenali). Sediakan juga **template CSV Ikatera** sebagai format cadangan.
3. Format kolom ekspor asli **harus dicek dari contoh file sungguhan** (toko milik anggota tim/kenalan, dengan izin tertulis). **Jangan menebak** nama kolom.
4. Data hasil impor ditandai `source = IMPORTED` dan label **"Data impor · diunggah <tanggal></tanggal>"** di UI. Data impor dipakai untuk analisis, omzet, dan prediksi. **Aksi ke marketplace** (stok, harga, pesanan) untuk toko mode impor hanya berupa **saran/checklist manual**, karena tidak ada koneksi tulis.
5. Data pribadi pembeli di file impor (nama, alamat, HP) **dibuang atau disamarkan saat impor** dan tidak disimpan.

### 2.4 Mode Koneksi Toko

| Mode          | Baca data      | Aksi ke marketplace   | Status lomba                                      |
| ------------- | -------------- | --------------------- | ------------------------------------------------- |
| `SIMULATED` | ✅             | ✅ (ke simulator)     | Dipakai untuk demo real-time                      |
| `IMPORTED`  | ✅ (dari file) | ❌ hanya saran manual | Dipakai untuk analisis data asli                  |
| `LIVE`      | ✅             | ✅                    | Stub; aktif setelah persetujuan partner API resmi |

Tim **boleh mendaftar** ke Shopee Open Platform / TikTok Shop Partner Center secara paralel, tetapi **tidak boleh bergantung** padanya untuk submission.

---

## 3. Perintah Chat

### 3.1 Format perintah singkat (slash command)

```
/ikatera@<MARKETPLACE>/<NAMA_TOKO>/<NAMA_PRODUK>
```

Semua bagian setelah `@` **opsional**, dibaca dari kiri ke kanan:

| Contoh                                           | Arti                                      |
| ------------------------------------------------ | ----------------------------------------- |
| `/ikatera`                                     | Ringkasan semua toko di semua marketplace |
| `/ikatera@semua`                               | Sama dengan di atas                       |
| `/ikatera@shopee`                              | Ringkasan semua toko di Shopee            |
| `/ikatera@shopee/TenunMamaRia`                 | Ringkasan toko TenunMamaRia di Shopee     |
| `/ikatera@shopee/TenunMamaRia/Selendang Sumba` | Detail satu produk di toko tersebut       |

Aturan parser:

1. `MARKETPLACE` tidak peka huruf besar/kecil. Nilai valid: `shopee`, `tokopedia`, `tiktok` (alias `tiktokshop`), `semua`.
2. Nama toko/produk dicocokkan dengan **pencarian mirip (fuzzy match)**. Kalau ada lebih dari satu kecocokan, agen **menanyakan** pilihan dalam bentuk tombol.
3. Kalau tidak ditemukan, agen membalas dengan saran yang paling mirip, **tidak menebak**.
4. Parser berjalan di **backend** (deterministik, ada unit test), **bukan** ditebak oleh LLM.

### 3.2 Bahasa bebas tetap didukung

Pengguna dengan literasi digital rendah tidak wajib menghafal format. Kalimat seperti *"berapa omzet Shopee bulan ini?"* atau *"ada pesanan baru?"* diproses agen dengan function calling. UI menyediakan **autocomplete** untuk slash command dan **kartu saran / chip** untuk pertanyaan umum.

---

## 4. Fitur & Alur Agen

### Alur 1: Ringkasan toko & omzet

`/ikatera@shopee/TenunMamaRia` → agen memanggil `get_sales_summary` + `get_top_products` → membalas dengan **kartu ringkasan** (omzet bulan ini vs bulan lalu, jumlah pesanan, rata-rata nilai per penjualan, 5 produk terlaris).

- **Semua angka dihitung di `services/sales.ts`**, bukan oleh LLM.
- LLM hanya merangkum dan menjelaskan dalam bahasa awam.

### Alur 2: Pesanan masuk real-time + konfirmasi stok (alur utama demo)

1. Pesanan baru masuk dari adapter → backend menyimpan dan membuat **notifikasi proaktif** di chat.
2. Agen mengecek stok di database. Kalau stok tercatat cukup, agen tetap **bertanya ke penjual** karena stok fisik bisa berbeda: *"Ada pesanan 2 Selendang Sumba dari Shopee. Stok tercatat 3. Barangnya ada?"* dengan tombol **Ada / Habis / Ada sebagian**.
3. Berdasarkan jawaban, agen menyusun rencana:
   - **Ada** → kartu persetujuan: *terima pesanan + kurangi stok 2 di Shopee, dan sinkronkan stok yang sama di Tokopedia & TikTok Shop*.
   - **Habis** → kartu persetujuan: *tolak/batalkan pesanan dengan alasan stok habis + set stok 0 di semua marketplace* (risiko TINGGI).
   - **Ada sebagian** → agen menanyakan jumlahnya, lalu menyusun rencana sesuai.
4. Penjual menyetujui → agen mengeksekusi lewat adapter → hasil dicatat di riwayat aktivitas.

### Alur 3: Tren pasar & produk baru

1. Perintah *"produk apa yang lagi hype?"* atau tombol "Lihat tren".
2. Agen memecah tugas: `get_market_trends` → `get_store_products` (bandingkan dengan katalog penjual) → `find_trend_gaps` (tren yang **belum** dijual penjual, cocok dengan kategori/keahliannya).
3. Agen membalas dengan 2–3 kartu saran: nama produk/kategori, marketplace tempat tren terjadi, indikator tren (mis. kenaikan penjualan kategori), **sumber + tanggal data**, dan alasan kenapa cocok untuk penjual ini.
4. Tombol **"Buatkan draf produk"** → agen menyusun draf (judul, deskripsi, saran kisaran harga dari data, kategori) → penjual mengedit → kartu persetujuan **"Pasang ke marketplace mana?"** (pilih satu atau beberapa) → konfirmasi ganda → `create_listing`.
5. Deskripsi buatan AI diberi label **"Dibuat dengan bantuan AI"** (sesuai kewajiban pencantuman promosi berbantuan AI dari Kemendag).

### Alur 4: Perintah tingkat tinggi (pemecahan tugas)

Contoh: *"Siapkan tokoku untuk bulan depan."* Agen menampilkan **rencana bernomor** (cek omzet & produk lambat laku → cek tren → saran restok → draf produk baru → saran penyesuaian harga), lalu menjalankan langkah RENDAH secara otomatis dan berhenti di setiap langkah yang butuh persetujuan.

### Alur 5: Agen proaktif (monitor)

1. **Job terjadwal** (`services/monitor.ts`) berjalan berkala (mis. tiap 15 menit; lebih cepat saat `DEMO_MODE=true`) dan memeriksa aturan pemicu **deterministik**:
   - **Batas waktu kirim:** pesanan belum dikirim dan batas kirim < 24 jam.
   - **Anomali penjualan:** penjualan 7 hari terakhir turun/naik > 30% dibanding rata-rata 4 minggu sebelumnya, per marketplace.
   - **Stok menipis:** prediksi stok habis < waktu produksi produk (lihat Alur 6).
2. Setiap pemicu membuat `ProactiveAlert`, lalu agen menyusun **pesan proaktif** di chat beserta **tawaran aksi** (mis. "Mau saya siapkan pengirimannya?" / "Mau saya cek penyebabnya?").
3. Anti-spam: maks. **5 pesan proaktif per hari** per penjual, pemicu yang sama tidak dikirim ulang dalam 24 jam, dan penjual bisa membisukan jenis peringatan tertentu.
4. Pemicu dihitung oleh kode; LLM hanya menyusun kalimat dan menawarkan langkah berikutnya.

### Alur 6: Prediksi stok habis + rencana produksi

1. Setiap produk punya `productionLeadDays` (berapa hari untuk membuat 1 batch) dan `batchSize`, diisi penjual saat menambah/mengedit produk.
2. `services/forecast.ts` menghitung:
   - **Laju penjualan harian** = rata-rata bergerak 14 hari (gabungan semua marketplace), dengan fallback 30 hari bila data sedikit.
   - **Perkiraan hari sampai habis** = stok saat ini ÷ laju harian.
   - **Tanggal mulai produksi** = tanggal perkiraan habis − `productionLeadDays` − buffer 3 hari.
   - **Jumlah saran produksi** = laju harian × (`productionLeadDays` + 14 hari), dibulatkan ke atas ke kelipatan `batchSize`.
3. Agen menyampaikan hasilnya dalam bahasa awam: *"Selendang Sumba diperkirakan habis dalam ±10 hari. Karena butuh 21 hari untuk menenun, produksinya sudah terlambat; sebaiknya mulai tenun 12 selendang hari ini dan pertimbangkan pre-order."*
4. Aksi yang ditawarkan: **buat rencana produksi** (LOW, disimpan di Ikatera) dan **tandai produk sebagai pre-order di marketplace** (MEDIUM).
5. Semua angka prediksi **wajib** menampilkan dasar hitungannya ("berdasarkan rata-rata 14 hari terakhir") dan disebut sebagai **perkiraan**. Bila tanggal mulai produksi sudah lewat, tampilkan sebagai **terlambat** (bukan tanggal di masa lalu tanpa penjelasan).
6. Model prediksi sengaja sederhana dan bisa dijelaskan di sesi tanya jawab. Model yang lebih canggih masuk roadmap.

### Alur 7: Aturan toko & tingkat otonomi

1. **Aturan toko** (`StoreRule`) adalah batasan yang **wajib** dipatuhi agen, dicek oleh `services/rules-engine.ts` **sebelum** setiap aksi. Jenis aturan yang didukung (pilih dari template, bukan teks bebas):
   - `MIN_PRICE`: harga produk/kategori tidak boleh di bawah nilai tertentu.
   - `MAX_PRICE_CHANGE_PCT`: perubahan harga maksimal X% sekali ubah.
   - `AUTO_ACCEPT_ORDER_MAX_QTY`: pesanan dengan jumlah ≤ N boleh diterima otomatis bila stok cukup.
   - `QUIET_HOURS`: agen tidak mengirim pesan proaktif pada jam tertentu.
   - `NEVER_AUTO`: jenis aksi tertentu selalu minta persetujuan.
2. **Tingkat otonomi** per penjual (3 pilihan):
   - **Selalu tanya** (`ALWAYS_ASK`, default): semua aksi MEDIUM/HIGH minta persetujuan.
   - **Seimbang** (`BALANCED`): aksi MEDIUM yang lolos aturan `AUTO_*` boleh dijalankan otomatis, lalu dilaporkan.
   - **Percaya penuh** (`FULL_TRUST`): sama dengan Seimbang + aksi MEDIUM lain boleh otomatis bila lolos semua aturan.
   - **Aksi HIGH selalu minta persetujuan + konfirmasi ganda di semua tingkat.** Ini tidak bisa diubah.
3. Aksi yang berjalan otomatis karena aturan **tetap dilaporkan** di chat ("Saya terima otomatis pesanan 1 Kopi Bajawa sesuai aturanmu") dan tercatat di riwayat aktivitas, dengan tombol **"Batalkan"** selama masih memungkinkan.
4. Agen boleh **mengusulkan** aturan baru dari kebiasaan penjual (mis. setelah 5× menyetujui pesanan kecil), tapi aturan **hanya aktif setelah penjual menyetujuinya**.
5. Bila aksi melanggar aturan, agen **tidak menjalankannya** dan menjelaskan aturan mana yang menghalangi.

---

## 5. Registry Tool & Tingkat Risiko

| Tool                              | Risiko                 | Fungsi                                                                 |
| --------------------------------- | ---------------------- | ---------------------------------------------------------------------- |
| `parse_command`                 | (kode, bukan tool LLM) | Parser slash command                                                   |
| `import_sales_report`           | (kode, bukan tool LLM) | Parser file laporan impor                                              |
| `list_connected_stores`         | LOW                    | Daftar toko terhubung per marketplace                                  |
| `get_sales_summary`             | LOW                    | Omzet per periode/marketplace/toko/produk (service deterministik)      |
| `get_top_products`              | LOW                    | Produk terlaris per marketplace                                        |
| `get_orders`                    | LOW                    | Pesanan berdasarkan status                                             |
| `get_stock`                     | LOW                    | Stok tercatat per produk & marketplace                                 |
| `get_store_products`            | LOW                    | Katalog produk penjual (dipakai Alur 3 untuk dibandingkan dengan tren) |
| `ask_seller_stock_confirmation` | LOW                    | Mengirim pertanyaan stok dengan tombol jawaban                         |
| `get_market_trends`             | LOW                    | Data tren dari tabel `MarketTrend` (dengan sumber)                   |
| `find_trend_gaps`               | LOW                    | Bandingkan tren dengan katalog penjual                                 |
| `create_listing_draft`          | LOW                    | Simpan draf produk di Ikatera (belum ke marketplace)                   |
| `get_shipping_deadlines`        | LOW                    | Pesanan yang mendekati batas waktu kirim                               |
| `get_sales_anomalies`           | LOW                    | Hasil deteksi anomali penjualan (service)                              |
| `forecast_stockout`             | LOW                    | Perkiraan hari stok habis per produk (service)                         |
| `create_production_plan`        | LOW                    | Simpan rencana produksi di Ikatera                                     |
| `get_store_rules`               | LOW                    | Baca aturan toko & tingkat otonomi                                     |
| `accept_order`                  | **MEDIUM**       | Terima pesanan di marketplace                                          |
| `update_stock`                  | **MEDIUM**       | Ubah stok di satu/beberapa marketplace                                 |
| `set_preorder_mode`             | **MEDIUM**       | Tandai produk sebagai pre-order di marketplace                         |
| `propose_store_rule`            | **MEDIUM**       | Usulkan aturan baru (aktif hanya setelah disetujui)                    |
| `publish_listing`               | **HIGH**         | Pasang produk baru ke marketplace                                      |
| `update_price`                  | **HIGH**         | Ubah harga produk aktif                                                |
| `reject_or_cancel_order`        | **HIGH**         | Tolak/batalkan pesanan                                                 |

**Alur keputusan eksekusi (di kode, urutan wajib):**

1. `rules-engine` mengecek semua `StoreRule` → kalau melanggar: **tolak**, jelaskan ke penjual.
2. Cek `riskLevel`:
   - LOW → jalankan.
   - HIGH → **selalu** `ApprovalRequest` + konfirmasi ganda.
   - MEDIUM → jalankan otomatis **hanya bila** tingkat otonomi + aturan `AUTO_*` mengizinkan; selain itu `ApprovalRequest`.
3. Cek mode toko: toko `IMPORTED` → aksi diubah menjadi **saran manual** (checklist), tidak dieksekusi.

- **LOW:** dijalankan otomatis.
- **MEDIUM:** kartu persetujuan (Setujui / Ubah / Tolak).
- **HIGH:** kartu persetujuan + **dialog konfirmasi kedua** yang menampilkan dampaknya (mis. "Pesanan dibatalkan, pembeli akan diberi tahu").
- Aksi yang menyentuh **lebih dari satu marketplace** sekaligus menampilkan daftar marketplace yang terdampak.

---

## 6. Tech Stack

| Lapisan   | Teknologi                                                    | Catatan                                                                    |
| --------- | ------------------------------------------------------------ | -------------------------------------------------------------------------- |
| Mobile    | **Flutter** (Dart, null-safety), Material 3            | Android; APK via **GitHub Releases**                                 |
| State     | **Riverpod**                                           |                                                                            |
| Routing   | **go_router**                                          |                                                                            |
| HTTP      | **dio**                                                |                                                                            |
| Grafik    | Library chart Flutter (pilih satu, mis. `fl_chart`)        | Kartu omzet                                                                |
| Backend   | **Node.js LTS + Express.js**, **TypeScript**     |                                                                            |
| ORM       | **Prisma ORM v7**                                      | Prisma adalah ORM, bukan database                                          |
| Database  | **Neon** (PostgreSQL serverless)                       |                                                                            |
| LLM       | **Gemini API** via SDK **`@google/genai`**     | Model lewat env                                                            |
| Validasi  | **zod**                                                |                                                                            |
| Real-time | **Server-Sent Events (SSE)**, fallback polling 5 detik | Notifikasi pesanan masuk                                                   |
| Deploy BE | **Vercel** (Vercel Functions, preset Express)          | Aktif hingga **19 Januari 2027**; job berkala lewat Vercel Schedules |

Semua versi **dipin** di `pubspec.yaml` / `package.json` dan dicatat di README. **Cek dokumentasi resmi terbaru** sebelum memakai API library yang belum ada di kode.

---

## 7. Struktur Repositori

### Frontend: `D:\Ikatara-CLIENT`

```
D:\Ikatara-CLIENT\
├── AGENTS.md
├── README.md
├── LICENSE
├── ASSETS_CREDITS.md
├── pubspec.yaml
├── android/
├── assets/
│   └── icons/                  # logo, app icon, ikon fitur (lihat §11.2)
├── lib/
│   ├── main.dart
│   ├── app/                    # router, theme, config
│   ├── core/                   # dio, SSE client, error, widget bersama
│   └── features/
│       ├── auth/
│       ├── stores/             # hubungkan toko marketplace (simulasi / impor)
│       ├── chat/               # room chat utama + side drawer + kartu-kartu agen
│       │   └── widgets/        # SalesSummaryCard, TopProductsCard, OrderAlertCard,
│       │                       # StockQuestionCard, TrendCard, ListingDraftCard,
│       │                       # ApprovalCard, AgentStepTimeline, ProactiveAlertCard,
│       │                       # ForecastCard, AutoActionCard, RuleBlockedCard
│       ├── approvals/          # antrean persetujuan
│       ├── store_rules/        # aturan toko & tingkat otonomi
│       ├── imports/            # unggah laporan + konfirmasi pemetaan kolom
│       ├── production/         # rencana produksi
│       ├── activity_log/       # riwayat aktivitas agen
│       └── dashboard/          # ringkasan omzet (non-chat)
└── test/
```

### Backend: `D:\Ikatara-BACKEND`

```
D:\Ikatara-BACKEND\
├── AGENTS.md
├── README.md
├── LICENSE
├── .env.example
├── package.json
├── tsconfig.json
├── prisma.config.ts
├── index.js                    # entrypoint Vercel: memakai dist/ hasil `npm run build`
├── docs/
│   ├── architecture.md
│   ├── api.md                  # kontrak API (sumber kebenaran untuk frontend)
│   └── marketplace-integration-plan.md   # rencana integrasi API resmi
├── prisma/
│   ├── schema.prisma
│   ├── migrations/
│   ├── seed.ts
│   └── seed-data/              # CSV observasi tren + kisaran harga + contoh laporan impor
├── src/
│   ├── main.ts                 # export app (Vercel) + listen() untuk lokal
│   ├── create-app.ts           # factory Express (dites dengan supertest)
│   ├── config/env.ts
│   ├── db/prisma.ts
│   ├── middleware/
│   ├── routes/                 # auth, stores, chat, orders, approvals, activity, rules, imports, production, demo
│   ├── services/
│   │   ├── sales.ts            # perhitungan omzet (wajib unit test)
│   │   ├── trends.ts           # analisis tren & gap
│   │   ├── stock-sync.ts       # sinkron stok lintas marketplace
│   │   ├── forecast.ts         # prediksi stok habis & rencana produksi (wajib unit test)
│   │   ├── monitor.ts          # job terjadwal pemicu proaktif
│   │   ├── rules-engine.ts     # aturan toko & tingkat otonomi (wajib unit test)
│   │   └── realtime.ts         # SSE broadcaster
│   ├── imports/
│   │   ├── parsers/            # parser laporan per marketplace + template Ikatera
│   │   └── column-mapper.ts    # pemetaan kolom fleksibel
│   ├── marketplaces/
│   │   ├── adapter.ts          # interface MarketplaceAdapter
│   │   ├── registry.ts         # pilih adapter sesuai marketplace & mode
│   │   ├── sim/                # SimShopee, SimTokopedia, SimTikTokShop
│   │   ├── real/               # stub adapter API resmi (belum aktif)
│   │   └── order-generator.ts  # pembuat pesanan sintetis (DEMO_MODE)
│   ├── chat/
│   │   └── command-parser.ts   # parser /ikatera@... (wajib unit test)
│   ├── agent/
│   │   ├── loop.ts
│   │   ├── planner.ts
│   │   ├── tools/
│   │   ├── registry.ts         # tool + riskLevel (statis)
│   │   ├── approval.ts
│   │   └── prompts/
│   └── generated/prisma/
└── tests/
```

### Kontrak API antar repositori

- `D:\Ikatara-BACKEND\docs\api.md` adalah satu-satunya sumber kebenaran untuk endpoint, request, dan response.
- Setiap kali endpoint berubah di backend, perbarui `docs/api.md` **sebelum** mengubah frontend.

---

## 8. Database (Prisma v7 + Neon)

### Koneksi

- `DATABASE_URL` = Neon **pooled** connection (host mengandung `-pooler`) untuk runtime.
- `DIRECT_URL` = Neon **direct** connection untuk Prisma CLI.
- `prisma.config.ts`:
  ```ts
  import "dotenv/config";
  import { defineConfig, env } from "prisma/config";

  export default defineConfig({
    schema: "prisma/schema.prisma",
    datasource: { url: env("DIRECT_URL") },
  });
  ```
- Runtime memakai driver adapter Neon, **satu instance** di `src/db/prisma.ts`:
  ```ts
  import { PrismaNeon } from "@prisma/adapter-neon";
  import { PrismaClient } from "../generated/prisma/client";

  const adapter = new PrismaNeon({ connectionString: process.env.DATABASE_URL });
  export const prisma = new PrismaClient({ adapter });
  ```

### Model inti

| Model                          | Isi penting                                                                                                                          |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------ |
| `User`                       | Penjual pemilik akun                                                                                                                 |
| `Store`                      | `marketplace` (enum), `name`, `mode` (`SIMULATED`/`IMPORTED`/`LIVE`), `userId`, `lastImportedAt`                     |
| `Product`                    | Produk induk milik penjual (satu produk bisa dijual di beberapa toko), `productionLeadDays`, `batchSize`                         |
| `Listing`                    | Produk di toko tertentu: `storeId`, `productId`, `externalId`, `price`, `stock`, `status`                                |
| `ListingDraft`               | Draf produk baru dari agen/penjual (belum dipasang), termasuk penanda konten AI                                                      |
| `Order` / `OrderItem`      | Pesanan per toko: status, total, waktu, batas kirim, `source` (`SIMULATED`/`IMPORTED`/`LIVE`)                                |
| `ProductionPlan`             | `productId`, `quantity`, `startBy`, `estimatedReadyAt`, `status`                                                           |
| `StoreRule`                  | `userId`, `type` (enum template), `params` (JSON), `active`, `proposedByAgent`, `approvedAt`                             |
| `AutonomySetting`            | `userId`, `level` (`ALWAYS_ASK`/`BALANCED`/`FULL_TRUST`)                                                                   |
| `ProactiveAlert`             | `type` (`SHIPPING_DEADLINE`/`SALES_ANOMALY`/`LOW_STOCK`), `payload`, `status`, `mutedUntil`                            |
| `ImportJob`                  | `storeId`, `fileName`, `rowsImported`, `columnMapping` (JSON), `status`, `createdAt`                                     |
| `MarketTrend`                | `marketplace`, `category`, `keyword`, `period`, `trendScore`, `growthPct`, `sourceUrl`, `checkedAt`, `isSynthetic` |
| `Conversation` / `Message` | Riwayat chat, termasuk `cardType` + `cardPayload` (JSON) untuk kartu                                                             |
| `AgentTask` / `AgentStep`  | Perintah, rencana, dan setiap tool call                                                                                              |
| `ApprovalRequest`            | `toolName`, `args`, `riskLevel`, `summary`, `affectedMarketplaces`, `status`, `decidedAt`                              |
| `AuditLog`                   | Semua aksi + siapa yang memutuskan (penjual, otomatis karena aturan, atau ditolak aturan)                                            |

### Aturan

1. Semua perubahan skema lewat `prisma migrate`.
2. Uang = **integer rupiah**.
3. Seed membuat: 1–2 akun demo, masing-masing dengan **3 toko** (Shopee, Tokopedia, TikTok Shop), 15–25 produk, riwayat pesanan **3 bulan** (supaya ada perbandingan omzet), data tren, `productionLeadDays` per produk (mis. tenun 21 hari, kopi 3 hari), dan beberapa skenario demo: produk yang stoknya tinggal sedikit, pesanan yang mendekati batas kirim, penurunan penjualan di satu marketplace, tren yang belum dijual penjual, serta 1 contoh file laporan impor sintetis.
4. Seed bisa dijalankan ulang untuk **reset akun demo**.
5. **Tidak ada data pribadi asli.** Nama pembeli, alamat, nomor HP semuanya fiktif.

---

## 9. Aturan Agen AI

### 9.1 Agent loop

```
Pesan/perintah atau event (pesanan baru, pemicu monitor)
  → command-parser (kalau diawali /ikatera)
  → Planner (Gemini): tentukan sub-tugas
  → Loop (maks. 8 langkah):
      Gemini memilih tool + argumen
      → validasi zod
      → rules-engine (melanggar aturan → tolak + jelaskan)
      → cek riskLevel di registry + tingkat otonomi
          LOW    → eksekusi
          MEDIUM → eksekusi otomatis bila diizinkan aturan, selain itu ApprovalRequest, hentikan loop
          HIGH   → ApprovalRequest (konfirmasi ganda), hentikan loop
      → cek mode toko (IMPORTED → saran manual)
      → simpan AgentStep + AuditLog
      → kirim hasil ke Gemini (functionResponse)
  → Balasan: teks singkat + kartu (cardType + cardPayload)
```

### 9.2 Aturan mutlak

1. **Approval gate ditegakkan di kode backend.** Tool MEDIUM/HIGH **hanya** dieksekusi oleh handler `POST /approvals/:id/approve` setelah status `APPROVED` dicek di DB, **kecuali** tool MEDIUM yang diizinkan `rules-engine` + tingkat otonomi. LLM tidak bisa melewatinya.
2. **LLM tidak menghitung angka.** Omzet, rata-rata, persentase, stok, prediksi, dan skor tren berasal dari service deterministik dengan unit test.
3. **Tren wajib bersumber.** Agen selalu menyertakan sumber + tanggal data tren dan label "Mode simulasi" bila datanya sintetis. Kalau data tidak ada, katakan tidak ada, **jangan mengarang**.
4. **Stok tidak diubah tanpa jawaban penjual.** Pesanan baru selalu memicu pertanyaan stok sebelum ada aksi.
5. **Balasan agen berbentuk kartu bila menampilkan data atau aksi**, bukan paragraf panjang.
6. Konten promosi buatan AI diberi label **"Dibuat dengan bantuan AI"**.
7. **Aturan toko dicek kode sebelum setiap aksi.** Agen tidak bisa mengubah, menonaktifkan, atau melewati aturan toko maupun tingkat otonomi; ia hanya bisa **mengusulkan**.
8. **Prediksi selalu disebut perkiraan** dan menampilkan dasar hitungannya.
9. **Aksi otomatis selalu dilaporkan** ke penjual dan tercatat di riwayat aktivitas.

### 9.3 Integrasi Gemini

- SDK `@google/genai`; model lewat env:
  - `GEMINI_MODEL_AGENT=gemini-3.8-flash`
  - `GEMINI_MODEL_LIGHT=gemini-3.5-flash-lite` (ringkasan, draf deskripsi)
- `functionDeclarations` dengan skema ketat; baca `response.functionCalls`; kirim hasil sebagai `functionResponse`.
- System prompt di `agent/prompts/`: peran (asisten toko), bahasa Indonesia sederhana, larangan mengarang angka/tren, kewajiban memakai tool, dan format balasan singkat.
- Timeout 30 detik, retry maks. 2× untuk 429/5xx. Gagal → pesan ramah + tombol "Coba lagi"; data/draf tidak boleh hilang.
- Batas pemakaian per akun demo (mis. 50 pesan agen/hari).
- **API key Gemini hanya di backend.** Tidak boleh ada di APK.

### 9.4 Real-time

- Endpoint `GET /events` (SSE, butuh token) mengirim event: `order.created`, `approval.created`, `approval.decided`, `agent.step`, `alert.created`.
- Flutter mendengarkan SSE saat aplikasi terbuka, dengan fallback polling 5 detik kalau koneksi SSE putus.
- Pesanan baru dan pemicu monitor langsung memunculkan pesan proaktif dari agen di chat.

---

## 10. Aturan Backend

1. Lapisan: `routes` → `services` → `prisma`/`marketplaces`.
2. Validasi semua input dengan **zod**; tolak yang tidak valid (400).
3. Format respons:
   ```json
   { "success": true, "data": { ... } }
   { "success": false, "error": { "code": "...", "message": "..." } }
   ```
4. Error handler terpusat, tanpa stack trace ke klien.
5. JWT; setiap query dibatasi ke data milik `userId` yang login.
6. `helmet`, CORS terbatas, rate limit (terutama `/chat` dan `/events`).
7. Env divalidasi saat startup.
8. `GET /health` untuk smoke test.
9. `idempotencyKey` untuk endpoint eksekusi aksi.
10. Endpoint `/demo/*` **hanya aktif** bila `DEMO_MODE=true`.

---

## 11. Aturan Mobile (Flutter)

### 11.1 Struktur & perilaku

1. Struktur **feature-first**; tiap fitur punya `data/`, `application/`, `presentation/`.
2. `API_BASE_URL` lewat `--dart-define`. **Tidak ada secret di APK.**
3. **Layar utama = room chat layar penuh, tanpa bottom navigation.** Navigasi lain (Ringkasan, Persetujuan, Rencana produksi, Aturan toko, Riwayat aktivitas, Toko terhubung, Pengaturan) ada di **side drawer** yang dibuka dari ikon ☰ di kiri atas. Top bar: ☰ · "Ikatera" + pemilih cakupan toko ("Semua toko ▾") · lonceng notifikasi (badge) · avatar.
4. Gaya room chat:
   - Pesan penjual: gelembung membulat di kanan.
   - Jawaban agen: **tanpa gelembung**, teks penuh lebar diawali ikon agen kecil; kartu data/aksi menyatu di jawaban; di bawahnya baris ikon aksi (salin, suka, tidak suka, ulangi).
   - Percakapan baru: sapaan besar + 4 kartu saran ("Omzet bulan ini", "Ada pesanan baru?", "Produk terlaris", "Lagi tren apa?").
   - Input berbentuk pill mengambang: "+" · placeholder "Tanya Ikatera atau ketik /ikatera..." · mikrofon/kirim, dengan teks di bawahnya "Ikatera bisa keliru. Aksi ke tokomu selalu menunggu persetujuanmu."
   - Saat agen bekerja: baris status (ikon agen beranimasi) yang bisa dibuka menjadi daftar langkah.
5. Setiap `cardType` dari backend punya widget sendiri. Kartu yang tidak dikenal ditampilkan sebagai teks biasa (tidak crash).
6. Input chat punya **autocomplete** `/ikatera@...` (marketplace → toko → produk) dan **chip** pertanyaan lanjutan.
7. Komponen bersama: `ApprovalCard` (Setujui / Ubah / Tolak), `RiskBadge` (warna + ikon + label), `AgentStepTimeline` (bisa dibuka/tutup di dalam chat), `SimulationBadge`, `ImportedDataBadge` ("Data impor · <tanggal></tanggal>"), `EmptyState`, `ErrorState`.
8. Approval HIGH selalu memunculkan dialog konfirmasi kedua.
9. Aksi yang dijalankan otomatis karena aturan tampil di chat dengan label **"Otomatis sesuai aturanmu"** + tombol "Batalkan" bila masih memungkinkan.
10. Kartu prediksi selalu menampilkan kata **"Perkiraan"** dan dasar hitungannya.
11. Koneksi lemah: timeout, pesan error jelas, banner "Sedang offline", pesan yang sedang diketik tidak hilang.
12. Aksesibilitas: target sentuh ≥48dp, teks ≥14sp (termasuk teks kecil di bawah input, label grafik, dan chip), kontras WCAG AA.
13. Bahasa UI: Indonesia sederhana; istilah teknis tidak tampil di UI penjual.

### 11.2 Identitas visual & warna

Sumber identitas: `assets/icons/` (logo K Ikatera + app icon). Semua warna lewat token di `lib/app/theme.dart`; **jangan hard-code warna** di widget.

| Token                                 | Terang      | Gelap       |
| ------------------------------------- | ----------- | ----------- |
| `bg`                                | `#F6F7FB` | `#0C1121` |
| `surface` (kartu)                   | `#FFFFFF` | `#151B2E` |
| `textPrimary`                       | `#0C1121` | `#EEF1F8` |
| `textSecondary`                     | `#4A5168` | `#A9B0C6` |
| `primary` (tombol, link, tab aktif) | `#2B67E3` | `#46A4E8` |
| `onPrimary`                         | `#FFFFFF` | `#0C1121` |
| `secondary` (violet)                | `#4E48DC` | `#9B93F5` |
| `accentText` (oranye untuk teks)    | `#A84B14` | `#F59A5C` |
| `userBubble`                        | `#E6EEFC` | `#1E2A4A` |
| `border`                            | `#E1E4EE` | `#252C42` |

| Risiko (fg; latar = fg 12%) | Terang      | Gelap       | Ikon + label                  |
| --------------------------- | ----------- | ----------- | ----------------------------- |
| LOW                         | `#0F7A5F` | `#2DD4A7` | centang · "Otomatis"         |
| MEDIUM                      | `#8A5A00` | `#F5B544` | tangan · "Perlu persetujuan" |
| HIGH                        | `#B3261E` | `#F2836B` | perisai · "Konfirmasi ganda" |

1. **Gradasi brand** `#46A4E8 → #4E48DC → #EE762F` **hanya** untuk logo, ikon agen, teks sapaan, dan splash.
2. Oranye murni `#EE762F` dan biru langit `#46A4E8` **dilarang** untuk teks/tombol di mode terang (kontras di atas putih < 3). Oranye tidak dipakai untuk status, supaya tidak tertukar dengan warna risiko.
3. Badge risiko **selalu** warna + ikon + label teks, tidak mengandalkan warna saja.
4. Chip marketplace: label teks + titik warna, **tanpa logo resmi marketplace**.
5. Ikon UI berupa ikon garis satu warna yang diwarnai lewat tema.
6. Aset gambar buatan AI dicatat di `ASSETS_CREDITS.md` dan Surat Pernyataan Orisinalitas.
7. **Menunggu keputusan tim:** bentuk bintang 4 sudut di logo (vs. belah ketupat bermotif tenun). Sampai diputuskan, jangan menambah bentuk sparkle/bintang baru di elemen UI lain.

---

## 12. Build, Rilis, Deploy

**APK**

1. Build dari `D:\Ikatara-CLIENT`: `flutter build apk --release --dart-define=API_BASE_URL=<url-backend-produksi>`
2. Signing key (`.jks`, `key.properties`) **tidak di-commit**.
3. Versi `1.0.0+1`, tag `v1.0.0` = versi submission.
4. GitHub Release berisi APK, instruksi instalasi, dan akun demo.
5. Uji di minimal 1 HP Android fisik.

**Backend**

1. `prisma migrate deploy` saat deploy.
2. `GET /health` OK, akun demo sudah di-seed, `DEMO_MODE=true` di lingkungan demo.
3. Deploy di **Vercel**. Entrypoint `index.js` memakai hasil `npm run build` (transpilasi TS milik Vercel belum mendukung TypeScript 7); jangan menamai file `src/app.*`, `src/index.*`, atau `src/server.*` karena Vercel memilihnya lebih dulu. Fungsi bisa tidur saat sepi: job berkala (generator pesanan, monitor) dijalankan **Vercel Schedules** yang memanggil endpoint internal, bukan `setInterval`; koneksi SSE `/events` bisa ditutup platform, jadi klien wajib menyambung ulang (fallback polling 5 detik).
4. Budget alert bila tier berbayar Gemini aktif.

**Env (`D:\Ikatara-BACKEND\.env.example`)**

```
NODE_ENV=development
PORT=3000
DATABASE_URL=
DIRECT_URL=
JWT_SECRET=
GEMINI_API_KEY=
GEMINI_MODEL_AGENT=gemini-3.8-flash
GEMINI_MODEL_LIGHT=gemini-3.5-flash-lite
CORS_ORIGIN=
DEMO_MODE=true
ORDER_GENERATOR_INTERVAL_SEC=180
AGENT_MAX_STEPS=8
AGENT_DAILY_LIMIT_PER_USER=50
```

---

## 13. Git & Kepatuhan Lomba

1. Dua repositori publik: `Ikatara-CLIENT` (utama, tempat APK) dan `Ikatara-BACKEND`. README utama menautkan repo backend di bagian atas. **Konfirmasi ke narahubung** apakah dua repo diperbolehkan.
2. Branch `main` / `dev` / `feat/<nama>`, Conventional Commits, PR dicek 1 anggota.
3. **Pembekuan kode 6 Januari 2027, 23.59 WIB**: tag `v1.0.0` di kedua repo. Setelah itu hanya perawatan.
4. README memuat 9 bagian wajib: project header, key features, tech stack, prerequisites, env variables, getting started, usage example, demo credentials, license & acknowledgments. Tambahkan: **penjelasan Mode Simulasi & Mode Impor**, link APK, link backend, dan pernyataan semua data sintetis.
5. Proposal & pitch deck menjelaskan secara jujur: integrasi marketplace memakai simulator dengan adapter yang siap dihubungkan ke API resmi (Shopee Open Platform, TikTok Shop Partner Center) setelah lolos persetujuan partner.

---

## 14. Testing Minimum

- **Unit:** `command-parser.ts` (semua bentuk perintah + kasus salah ketik), `sales.ts` (omzet, rata-rata, perbandingan periode), `stock-sync.ts`, `forecast.ts` (laju harian, hari sampai habis, tanggal mulai produksi, data sedikit/nol), `rules-engine.ts` (setiap jenis aturan + kombinasi tingkat otonomi; **HIGH tidak pernah otomatis**), `monitor.ts` (setiap pemicu + anti-spam), parser impor (file contoh valid & kolom tidak dikenal), dan approval gate (tool MEDIUM/HIGH tidak jalan tanpa `APPROVED` kecuali diizinkan aturan untuk MEDIUM).
- **Integration:** alur pesanan masuk → pertanyaan stok → approval → stok tersinkron di 3 marketplace (Gemini di-mock).
- **Widget (Flutter):** `ApprovalCard`, `RiskBadge`, `StockQuestionCard`.
- **Smoke test:** install APK → login demo → `/ikatera` → picu pesanan simulasi → konfirmasi stok → setujui → lihat tren → buat draf → cek riwayat.

---

## 15. Skenario Video Demo (90 detik–3 menit, satu take)

1. Login akun demo → layar chat; agen langsung menyapa dengan **peringatan proaktif** (batas kirim + stok menipis) (≈15 dtk)
2. Ketik `/ikatera@shopee/TenunMamaRia` → kartu omzet + produk terlaris (≈20 dtk)
3. Ketuk peringatan stok → kartu **prediksi stok habis + rencana produksi** → simpan rencana (≈25 dtk)
4. Picu pesanan simulasi → agen bertanya stok → jawab "Ada" → kartu persetujuan → setujui → timeline tool call + stok tersinkron di 3 marketplace (≈40 dtk)
5. Buka **Aturan Toko**, aktifkan "pesanan ≤ 2 barang boleh diterima otomatis" → picu pesanan kecil → agen menerima otomatis dan **melapor**; coba ubah harga di bawah harga minimum → agen **menolak karena aturan** (≈40 dtk)
6. "Lagi tren apa?" → kartu tren → "Buatkan draf" → konfirmasi ganda (≈25 dtk)
7. Riwayat aktivitas: aksi otomatis vs disetujui tercatat (≈10 dtk)

> Total ±3 menit; latih supaya pas. Kalau terlalu panjang, persingkat langkah 6.

**Angka contoh yang dipakai bersama** (mockup, seed, dan video harus sama):

- Aturan harga minimum tenun: **Rp200.000**; permintaan yang ditolak: "turunkan harga selendang jadi Rp150.000".
- Selendang Tenun Sumba: stok 3, 4 terjual dalam 14 hari terakhir (±0,3/hari), habis ±10 hari lagi, waktu tenun 21 hari, batch 4 → produksi **terlambat**, saran tenun **12** lembar.
- Penjualan Kopi Flores Bajawa di TikTok Shop turun **±32%** minggu ini.
- 3 pesanan Shopee harus dikirim besok.

---

## 16. Definition of Done

- [ ] Jalan end-to-end dari APK ke backend produksi
- [ ] Angka dari service deterministik, bukan LLM
- [ ] Aksi MEDIUM/HIGH lewat approval gate di backend (MEDIUM otomatis hanya lewat rules-engine)
- [ ] Langkah agen tercatat di `AgentStep` + `AuditLog`
- [ ] Label "Mode simulasi" / "Data impor" tampil di data terkait
- [ ] Tidak ada secret / data pribadi asli
- [ ] Test terkait lulus, README & `docs/api.md` diperbarui

---

## 17. Larangan Keras

- ❌ Scraping marketplace atau memakai kredensial toko orang lain
- ❌ Mengklaim terhubung ke API resmi marketplace padahal memakai simulator
- ❌ LLM menghitung angka atau mengarang tren/prediksi
- ❌ Agen mengubah atau melewati aturan toko / tingkat otonomi; aksi HIGH berjalan otomatis
- ❌ Menyimpan data pribadi pembeli dari file impor
- ❌ Mengubah stok/harga/pesanan tanpa `ApprovalRequest` berstatus `APPROVED` (kecuali MEDIUM yang diizinkan aturan)
- ❌ Secret di Flutter/APK/repo; data pribadi asli
- ❌ Kode tanpa atribusi/lisensi; platform no-code untuk arsitektur inti
- ❌ Logo resmi marketplace atau elemen merek perusahaan lain di UI
- ❌ Mengubah kode inti setelah 6 Januari 2027 23.59 WIB
- ❌ Bekerja di luar `D:\Ikatara-CLIENT` dan `D:\Ikatara-BACKEND`

---

## 18. Catatan untuk AI Coding Agent

- Satu fitur kecil per sesi; jelaskan perubahan yang dibuat.
- Urutan pengerjaan yang disarankan:
  1. Skema DB + seed
  2. Adapter simulator + generator pesanan
  3. `sales.ts` + command parser
  4. Agent loop + approval gate
  5. SSE
  6. Chat UI + kartu
  7. Rules engine + tingkat otonomi
  8. Forecast + monitor proaktif
  9. Mode impor laporan
  10. Tren & draf produk
  11. Polish & test
- Tulis kode yang bisa dijelaskan anggota tim di sesi tanya jawab Final.
- Kalau ragu soal scope atau aturan lomba, **berhenti dan tanyakan**.
