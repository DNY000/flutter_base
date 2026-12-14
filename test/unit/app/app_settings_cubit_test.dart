import 'package:base_project/app/cubit/app_settings_cubit.dart';
import 'package:base_project/core/storage/local_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppSettingsCubit', () {
    test('khôi phục ThemeMode đã lưu từ LocalStorage và cập nhật bền vững',
        () async {
      SharedPreferences.setMockInitialValues({'THEME_MODE': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageImpl(prefs: prefs);

      final cubit = AppSettingsCubit(localStorage: storage);
      addTearDown(cubit.close);

      expect(cubit.state.themeMode, ThemeMode.dark);

      await cubit.toggleDarkMode();
      expect(cubit.state.themeMode, ThemeMode.light);
      expect(storage.getThemeMode(), 'light');

      await cubit.setThemeMode(ThemeMode.system);
      expect(cubit.state.themeMode, ThemeMode.system);
      expect(storage.getThemeMode(), 'system');
    });

    test('fallback về ThemeMode.system khi dữ liệu lưu không hợp lệ', () async {
      SharedPreferences.setMockInitialValues({'THEME_MODE': 'corrupted'});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageImpl(prefs: prefs);

      final cubit = AppSettingsCubit(localStorage: storage);
      addTearDown(cubit.close);

      expect(cubit.state.themeMode, ThemeMode.system);
    });
  });
}
