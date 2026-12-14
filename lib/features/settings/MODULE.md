# Module: Settings (`settings`)

- **Responsibility:** Trung tâm cài đặt ứng dụng dành cho người dùng di động: chuyển đổi Theme (System/Light/Dark), ngôn ngữ (VI/EN), bật/tắt khóa sinh trắc học, đánh giá ứng dụng, xem phiên bản app, đăng xuất và xóa tài khoản (tuân thủ App Store Guideline 5.1.1(v)).
- **Public API:**
  - `SettingsPage`
- **Internals:**
  - `_SettingsPageState`
- **Boundaries:**
  - Phụ thuộc: `app/cubit` (`AppSettingsCubit`), `core/services` (`IBiometricService`, `IDeviceInfoService`, `IAppReviewService`), `core/storage` (`ILocalStorage`), `features/auth` (public API `AuthBloc`/`AuthEvent`).
