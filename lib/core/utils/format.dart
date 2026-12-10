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
