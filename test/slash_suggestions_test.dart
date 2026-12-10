import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/features/chat/application/slash_suggestions.dart';

void main() {
  test('bukan slash → kosong', () {
    expect(slashSuggestions('omzet'), isEmpty);
    expect(slashSuggestions(''), isEmpty);
  });

  test('"/" dan "/ika" → perintah dasar + marketplace', () {
    for (final input in ['/', '/ika', '/ikatera']) {
      expect(slashSuggestions(input), containsAll(['/ikatera', '/ikatera@semua', '/ikatera@shopee', '/ikatera@tiktok']));
    }
  });

  test('marketplace sebagian → marketplace yang cocok', () {
    expect(slashSuggestions('/ikatera@sho'), ['/ikatera@shopee']);
    expect(slashSuggestions('/ikatera@ti'), ['/ikatera@tiktok']);
  });

  test('marketplace lengkap → toko (tidak peka huruf besar)', () {
    expect(slashSuggestions('/ikatera@Shopee'), contains('/ikatera@shopee/TenunMamaRia'));
    expect(slashSuggestions('/ikatera@tiktokshop'), isNotEmpty);
  });

  test('toko lengkap → produk; produk sebagian → produk cocok', () {
    expect(slashSuggestions('/ikatera@shopee/TenunMamaRia'), contains('/ikatera@shopee/TenunMamaRia/Selendang Tenun Sumba'));
    expect(slashSuggestions('/ikatera@shopee/TenunMamaRia/kopi'), ['/ikatera@shopee/TenunMamaRia/Kopi Flores Bajawa 250 g']);
  });

  test('marketplace tidak dikenal → kosong', () {
    expect(slashSuggestions('/ikatera@lazada/x'), isEmpty);
  });
}
