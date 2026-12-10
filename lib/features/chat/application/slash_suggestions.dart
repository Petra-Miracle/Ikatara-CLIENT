import '../../../core/marketplace.dart';

/// Toko & produk untuk autocomplete, dari `GET /stores` (lihat `storesProvider`).
/// Parser sebenarnya tetap di backend (AGENTS.md §3.1 butir 4); ini hanya
/// bantuan mengetik. [demo] = data contoh untuk tes & galeri.
class SlashCatalog {
  const SlashCatalog({required this.stores, required this.products});

  final Map<Marketplace, List<String>> stores;
  final List<String> products;

  static const empty = SlashCatalog(stores: {}, products: []);

  static const demo = SlashCatalog(
    stores: {
      Marketplace.shopee: ['TenunMamaRia'],
      Marketplace.tokopedia: ['TenunMamaRia'],
      Marketplace.tiktokShop: ['tenunmamaria'],
    },
    products: ['Selendang Tenun Sumba', 'Kopi Flores Bajawa 250 g', 'Tas Anyaman Lontar', 'Gelang Manik Sumba'],
  );
}

const _mpSlug = {
  Marketplace.shopee: 'shopee',
  Marketplace.tokopedia: 'tokopedia',
  Marketplace.tiktokShop: 'tiktok',
};

Marketplace? _mpFromSlug(String s) {
  final v = s.toLowerCase();
  if (v == 'tiktokshop') return Marketplace.tiktokShop;
  for (final e in _mpSlug.entries) {
    if (e.value == v) return e.key;
  }
  return null;
}

/// Saran pelengkap untuk teks yang sedang diketik: marketplace → toko → produk.
/// Mengembalikan teks perintah lengkap (siap menggantikan isi input).
List<String> slashSuggestions(String input, {SlashCatalog catalog = SlashCatalog.demo}) {
  final text = input.trimLeft();
  if (!text.startsWith('/')) return const [];
  const base = '/ikatera';
  if (!text.contains('@')) {
    if (!base.startsWith(text.toLowerCase()) && text.toLowerCase() != base) return const [];
    return [base, '$base@semua', for (final s in _mpSlug.values) '$base@$s'];
  }
  if (!text.toLowerCase().startsWith('$base@')) return const [];
  final parts = text.substring(base.length + 1).split('/');
  bool starts(String candidate, String typed) => candidate.toLowerCase().startsWith(typed.toLowerCase());

  if (parts.length == 1) {
    return [
      for (final s in ['semua', ..._mpSlug.values])
        if (starts(s, parts[0]) && s != parts[0].toLowerCase()) '$base@$s',
      // Marketplace sudah lengkap → tawarkan tokonya.
      if (_mpFromSlug(parts[0]) case final mp?)
        for (final store in catalog.stores[mp] ?? const <String>[]) '$base@${parts[0].toLowerCase()}/$store',
    ];
  }
  final mp = _mpFromSlug(parts[0]);
  if (mp == null) return const [];
  final stores = catalog.stores[mp] ?? const <String>[];
  if (parts.length == 2) {
    return [
      for (final s in stores)
        if (starts(s, parts[1]) && s != parts[1]) '$base@${parts[0]}/$s',
      if (stores.contains(parts[1]))
        for (final p in catalog.products) '$base@${parts[0]}/${parts[1]}/$p',
    ];
  }
  return [
    for (final p in catalog.products)
      if (starts(p, parts[2]) && p != parts[2]) '$base@${parts[0]}/${parts[1]}/$p',
  ];
}
