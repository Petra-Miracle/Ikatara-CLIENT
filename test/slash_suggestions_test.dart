import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/features/chat/application/slash_suggestions.dart';

void main() {
  test('bukan slash → kosong', () {
    expect(slashSuggestions('omzet'), isEmpty);
    expect(slashSuggestions(''), isEmpty);
  });

  test('"/" dan "/ika" → perintah dasar + marketplace', () {
    for (final input in ['/', '/ika', '/ikatara']) {
      expect(slashSuggestions(input), containsAll(['/ikatara', '/ikatara@semua', '/ikatara@shopee', '/ikatara@tiktok']));
    }
  });

  test('marketplace sebagian → marketplace yang cocok', () {
    expect(slashSuggestions('/ikatara@sho'), ['/ikatara@shopee']);
    expect(slashSuggestions('/ikatara@ti'), ['/ikatara@tiktok']);
  });

  test('marketplace lengkap → toko (tidak peka huruf besar)', () {
    expect(slashSuggestions('/ikatara@Shopee'), contains('/ikatara@shopee/TenunMamaRia'));
    expect(slashSuggestions('/ikatara@tiktokshop'), isNotEmpty);
  });

  test('toko lengkap → produk; produk sebagian → produk cocok', () {
    expect(slashSuggestions('/ikatara@shopee/TenunMamaRia'), contains('/ikatara@shopee/TenunMamaRia/Selendang Tenun Sumba'));
    expect(slashSuggestions('/ikatara@shopee/TenunMamaRia/kopi'), ['/ikatara@shopee/TenunMamaRia/Kopi Flores Bajawa 250 g']);
  });

  test('marketplace tidak dikenal → kosong', () {
    expect(slashSuggestions('/ikatara@lazada/x'), isEmpty);
  });
}
