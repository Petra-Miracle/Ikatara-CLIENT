const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// "8 Des 2026".
String formatShortDate(DateTime date) => '${date.day} ${_bulan[date.month - 1]} ${date.year}';

/// "18 Des" (tanpa tahun).
String formatDayMonth(DateTime date) => '${date.day} ${_bulan[date.month - 1]}';

/// Format tampilan saja. Angka (harga, ongkir, total) selalu berasal dari
/// backend dalam integer rupiah; aplikasi tidak menghitung ulang.
String formatRupiah(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}Rp$buffer';
}

/// Persen dari backend (sudah dihitung server), mis. 14 → "+14%", -32 → "−32%".
String formatSignedPercent(int pct) => pct > 0 ? '+$pct%' : pct < 0 ? '\u2212${pct.abs()}%' : '0%';

/// "baru saja", "10 menit lalu", "3 jam lalu", "2 hari lalu".
String formatRelativePast(DateTime time, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.inMinutes < 1) return 'baru saja';
  if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
  if (diff.inDays < 1) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

/// "Kedaluwarsa dalam 23 jam" / "Kedaluwarsa dalam 15 menit" / "Sudah kedaluwarsa".
String formatExpiry(DateTime expiresAt, {DateTime? now}) {
  final left = expiresAt.difference(now ?? DateTime.now());
  if (left.inSeconds <= 0) return 'Sudah kedaluwarsa';
  if (left.inHours >= 1) return 'Kedaluwarsa dalam ${left.inHours} jam';
  final minutes = left.inMinutes < 1 ? 1 : left.inMinutes;
  return 'Kedaluwarsa dalam $minutes menit';
}

/// Persen desimal dari backend (sudah dibulatkan server ke 1 desimal), format
/// Indonesia: 50.5 → "+50,5%", -32 → "−32%", 0 → "0%". null → null
/// (belum ada pembanding; jangan tampilkan angka karangan).
String? formatPercentChange(double? pct) {
  if (pct == null) return null;
  final abs = pct.abs();
  final text = abs == abs.roundToDouble() ? abs.toStringAsFixed(0) : abs.toStringAsFixed(1).replaceAll('.', ',');
  if (pct > 0) return '+$text%';
  if (pct < 0) return '−$text%';
  return '0%';
}

/// "10 Des · 14.05", dipakai untuk batas kirim pesanan. Jam lokal perangkat.
String formatDayMonthTime(DateTime date) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${formatDayMonth(date)} · ${two(date.hour)}.${two(date.minute)}';
}
