import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tempat menyimpan pilihan tema. Diabstraksi supaya test tidak butuh plugin native.
abstract class ThemeModeStorage {
  Future<ThemeMode?> read();
  Future<void> write(ThemeMode mode);
}

/// Memakai penyimpanan yang sudah ada di aplikasi (sama seperti sesi login),
/// dengan kunci sendiri sehingga tidak ikut terhapus saat keluar akun.
class DeviceThemeModeStorage implements ThemeModeStorage {
  const DeviceThemeModeStorage([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;
  static const _key = 'ikatara.themeMode';

  @override
  Future<ThemeMode?> read() async => ThemeMode.values.asNameMap()[await _storage.read(key: _key)];

  @override
  Future<void> write(ThemeMode mode) => _storage.write(key: _key, value: mode.name);
}

/// Untuk test.
class MemoryThemeModeStorage implements ThemeModeStorage {
  MemoryThemeModeStorage([this.mode]);

  ThemeMode? mode;

  @override
  Future<ThemeMode?> read() async => mode;

  @override
  Future<void> write(ThemeMode value) async => mode = value;
}

/// Pilihan tema tersimpan; belum pernah memilih atau gagal dibaca → ikuti HP.
Future<ThemeMode> loadThemeMode(ThemeModeStorage storage) async {
  try {
    return await storage.read().timeout(const Duration(seconds: 2)) ?? ThemeMode.system;
  } catch (_) {
    return ThemeMode.system;
  }
}

final themeModeStorageProvider = Provider<ThemeModeStorage>((ref) => const DeviceThemeModeStorage());

/// Tema saat aplikasi dibuka; diisi `main()` dari penyimpanan.
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

/// Mode tema; default mengikuti pengaturan HP. Pilihan penjual disimpan di
/// perangkat, jadi tetap berlaku setelah aplikasi ditutup.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(initialThemeModeProvider);

  Future<void> set(ThemeMode mode) async {
    state = mode;
    try {
      await ref.read(themeModeStorageProvider).write(mode);
    } catch (_) {
      // Gagal menyimpan: tema tetap berganti untuk sesi ini.
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
