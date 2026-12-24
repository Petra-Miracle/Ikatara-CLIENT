import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ikatara/app/theme_mode.dart';

class _BrokenStorage implements ThemeModeStorage {
  @override
  Future<ThemeMode?> read() async => throw Exception('rusak');

  @override
  Future<void> write(ThemeMode mode) async => throw Exception('rusak');
}

/// Meniru membuka aplikasi: baca penyimpanan, lalu buat provider baru.
Future<ProviderContainer> open(ThemeModeStorage storage) async {
  final initial = await loadThemeMode(storage);
  final container = ProviderContainer(overrides: [
    themeModeStorageProvider.overrideWithValue(storage),
    initialThemeModeProvider.overrideWithValue(initial),
  ]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pilihan tema bertahan setelah aplikasi ditutup dan dibuka lagi', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = DeviceThemeModeStorage();
    expect((await open(storage)).read(themeModeProvider), ThemeMode.system);
    for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
      await (await open(storage)).read(themeModeProvider.notifier).set(mode);
      expect((await open(storage)).read(themeModeProvider), mode);
    }
  });

  test('isi penyimpanan tidak dikenal → ikuti HP', () async {
    FlutterSecureStorage.setMockInitialValues({'ikatara.themeMode': 'ungu'});
    expect(await loadThemeMode(const DeviceThemeModeStorage()), ThemeMode.system);
  });

  test('penyimpanan rusak → ikuti HP, tema tetap bisa diganti', () async {
    final container = await open(_BrokenStorage());
    expect(container.read(themeModeProvider), ThemeMode.system);
    await container.read(themeModeProvider.notifier).set(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);
  });
}
