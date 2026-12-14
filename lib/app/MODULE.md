# Module: App (`app`)

- **Responsibility:** Điểm cấu hình cấp ứng dụng và vỏ khung hiển thị (Presentation Shell), bao gồm quản lý điều hướng (`router`), Design System Tokens (`theme`), các hằng số tĩnh (`constants`), và Widget gốc khởi chạy (`app.dart`).
- **Public API:**
  - `MyApp` (Root Widget)
  - `AppRouter`, `RouteNames`, `GoRouterRefreshStream`, `MainShellPage`
  - `AppSettingsCubit`, `AppSettingsState`
  - `AppTheme`, `AppTokens`, `AppColors`, `AppTypography`, `AppDimensions`
  - `AppConstants`
- **Internals:**
  - `_MyAppState`
  - Private routing transition builders (`_buildPageWithFadeTransition`, `_buildPageWithSlideTransition`).
- **Boundaries:**
  - Phụ thuộc: `core` (Config, DI, Logger, Services), `features/auth` (AuthBloc, LoginPage), `features/home` (HomePage), `features/shop` (ShopCatalogPage, ProductDetailPage, CartPage).
  - Không truy cập private internals của các feature.
