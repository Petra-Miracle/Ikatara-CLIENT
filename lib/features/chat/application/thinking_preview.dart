// Bentuk kerangka jawaban saat agen berpikir, ditebak dari kalimat penjual.
// Ini hanya tampilan (perkiraan bentuk balasan), bukan jawaban: sapaan tidak
// memunculkan kerangka grafik, pertanyaan omzet memunculkan kerangka grafik,
// pertanyaan daftar (pesanan, stok, terlaris, tren) memunculkan kerangka
// daftar, dan pertanyaan lain memunculkan baris teks seolah agen mengetik.

/// Bentuk kerangka yang ditampilkan di bawah "Ikatara sedang berpikir".
enum ThinkingPreview {
  /// Sapaan/obrolan singkat: tanpa kerangka, cukup status berpikir.
  none,

  /// Jawaban berupa teks: beberapa baris berkilau.
  text,

  /// Jawaban berupa daftar kartu (pesanan, stok, produk, tren, persetujuan).
  list,

  /// Jawaban berupa ringkasan angka + grafik (omzet, prediksi stok).
  chart,
}

// Urutan penting: grafik dicek sebelum daftar ("omzet produk terlaris" = grafik).
const _chartWords = [
  'omzet', 'omset', 'pendapatan', 'penghasilan', 'penjualan', 'grafik', 'chart', 'statistik',
  'ringkas', 'ringkasan', 'laporan', 'banding', 'perbandingan', 'prediksi', 'perkiraan', 'produksi',
  'kapan habis', 'untung', 'rata-rata',
];

const _listWords = [
  'pesanan', 'order', 'stok', 'stock', 'terlaris', 'laris', 'produk', 'barang', 'tren', 'trend', 'hype',
  'draf', 'draft', 'aturan', 'kirim', 'batas', 'persetujuan', 'pre-order', 'preorder', 'batalkan',
  'pasang', 'harga', 'toko', 'shopee', 'tokopedia', 'tiktok', 'siapkan',
];

const _smallTalk = [
  'hai', 'hi', 'halo', 'hallo', 'hello', 'helo', 'hey', 'hei', 'pagi', 'siang', 'sore', 'malam',
  'selamat pagi', 'selamat siang', 'selamat sore', 'selamat malam', 'makasih', 'terima kasih',
  'trims', 'thanks', 'thank you', 'ok', 'oke', 'okay', 'sip', 'mantap', 'baik', 'apa kabar',
  'tes', 'test', 'p', 'assalamualaikum', 'salam', 'siap', 'ya', 'iya', 'tidak', 'nggak', 'gak',
];

/// Tebak bentuk jawaban dari kalimat terakhir penjual.
ThinkingPreview thinkingPreviewFor(String? prompt) {
  final text = (prompt ?? '').toLowerCase().trim();
  if (text.isEmpty) return ThinkingPreview.text;
  // Perintah singkat /ikatara@... selalu menghasilkan kartu ringkasan omzet.
  if (text.startsWith('/ikatara')) return ThinkingPreview.chart;
  // Jawaban tombol stok ("Ada", "Ada 2", "Habis") → kartu persetujuan.
  if (RegExp(r'^(ada( \d+)?|habis)$').hasMatch(text)) return ThinkingPreview.list;

  bool has(String word) => RegExp('(^|[^a-z])${RegExp.escape(word)}(\$|[^a-z])').hasMatch(text);
  if (_chartWords.any(has)) return ThinkingPreview.chart;
  if (_listWords.any(has)) return ThinkingPreview.list;

  final words = text.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final plain = words.join(' ');
  if (_smallTalk.contains(plain) || words.length <= 2) return ThinkingPreview.none;
  // Sapaan + sedikit basa-basi ("halo ikatara", "hai, apa kabar?").
  if (words.length <= 4 && _smallTalk.any((w) => plain.startsWith('$w ') || plain.endsWith(' $w'))) {
    return ThinkingPreview.none;
  }
  return ThinkingPreview.text;
}
