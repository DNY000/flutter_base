/*
 * ==============================================================================
 * [AppSettingsCubit] - Quản Lý Trạng Thái Cài Đặt Toàn Cục (ThemeMode)
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Lưu và khôi phục chế độ giao diện (`system` / `light` / `dark`) qua `ILocalStorage`.
 *
 * 🇬🇧 ENGLISH:
 * - Manages persisted global UI settings such as `ThemeMode`.
 * ==============================================================================
 */

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/storage/local_storage.dart';

class AppSettingsState extends Equatable {
  final ThemeMode themeMode;

  const AppSettingsState({this.themeMode = ThemeMode.system});

  AppSettingsState copyWith({ThemeMode? themeMode}) {
    return AppSettingsState(themeMode: themeMode ?? this.themeMode);
  }

  @override
  List<Object?> get props => [themeMode];
}

class AppSettingsCubit extends Cubit<AppSettingsState> {
  final ILocalStorage _localStorage;

  AppSettingsCubit({required ILocalStorage localStorage})
      : _localStorage = localStorage,
        super(
          AppSettingsState(
            themeMode: parseThemeMode(localStorage.getThemeMode()),
          ),
        );

  static ThemeMode parseThemeMode(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) return;
    emit(state.copyWith(themeMode: mode));
    await _localStorage.setThemeMode(serializeThemeMode(mode));
  }

  Future<void> toggleDarkMode() async {
    final next =
        state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }
}
