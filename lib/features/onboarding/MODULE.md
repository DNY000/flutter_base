# Module: Onboarding (`onboarding`)

- **Responsibility:** Hiển thị luồng giới thiệu lần đầu cài đặt ứng dụng (3 bước), đánh dấu hoàn tất qua `ILocalStorage.setIsFirstInstall(false)` và điều hướng tới màn hình đăng nhập.
- **Public API:**
  - `OnboardingPage`
- **Internals:**
  - `_OnboardingSlide`, `_OnboardingPageState`
- **Boundaries:**
  - Phụ thuộc: `core/storage` (`ILocalStorage`), `core/di` (`sl`), `app/router` (`RouteNames`), `shared/widgets`.
  - Không phụ thuộc chéo vào các feature khác.
