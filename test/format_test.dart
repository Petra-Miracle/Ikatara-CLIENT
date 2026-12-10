import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/core/utils/format.dart';

void main() {
  test('formatRupiah', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(950), 'Rp950');
    expect(formatRupiah(55000), 'Rp55.000');
    expect(formatRupiah(1950000), 'Rp1.950.000');
    expect(formatRupiah(-35000), '-Rp35.000');
  });

  test('formatRelativePast & formatExpiry', () {
    final now = DateTime(2026, 12, 8, 12);
    expect(formatRelativePast(now.subtract(const Duration(seconds: 20)), now: now), 'baru saja');
    expect(formatRelativePast(now.subtract(const Duration(minutes: 10)), now: now), '10 menit lalu');
    expect(formatRelativePast(now.subtract(const Duration(hours: 3)), now: now), '3 jam lalu');
    expect(formatExpiry(now.add(const Duration(hours: 23, minutes: 5)), now: now), 'Kedaluwarsa dalam 23 jam');
    expect(formatExpiry(now.add(const Duration(minutes: 15)), now: now), 'Kedaluwarsa dalam 15 menit');
    expect(formatExpiry(now.subtract(const Duration(minutes: 1)), now: now), 'Sudah kedaluwarsa');
  });
}
