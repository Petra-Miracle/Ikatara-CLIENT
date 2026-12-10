import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Marketplace yang didukung. Nilai API sama dengan enum `Marketplace` di
/// backend: `SHOPEE` / `TOKOPEDIA` / `TIKTOK_SHOP`.
enum Marketplace {
  shopee('SHOPEE', 'Shopee'),
  tokopedia('TOKOPEDIA', 'Tokopedia'),
  tiktokShop('TIKTOK_SHOP', 'TikTok Shop');

  const Marketplace(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static Marketplace fromApi(String value) {
    for (final m in values) {
      if (m.apiValue == value) return m;
    }
    throw FormatException('Marketplace tidak dikenal: $value');
  }

  /// Versi aman untuk data dari server: nilai tak dikenal → null.
  static Marketplace? tryFromApi(Object? value) {
    for (final m in values) {
      if (m.apiValue == value) return m;
    }
    return null;
  }

  /// Warna titik chip (bukan logo resmi marketplace).
  Color dotColor(IkateraColors c) => switch (this) {
        Marketplace.shopee => c.shopee,
        Marketplace.tokopedia => c.tokopedia,
        Marketplace.tiktokShop => c.tiktokShop,
      };
}
