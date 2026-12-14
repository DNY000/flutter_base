/*
 * ==============================================================================
 * [AppRouter]
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Quản trị điều hướng tập trung với [GoRouter]:
 *   1. Auth Guard & Reactive Redirect lắng nghe [AuthBloc].
 *   2. [StatefulShellRoute.indexedStack] cho Bottom Navigation Bar giữ nguyên state từng tab.
 *   3. Tích hợp [AnalyticsNavigatorObserver] tự động ghi nhận screen views.
 *   4. Trang 404 tuân thủ ThemeData & l10n.
 *
 * 🇬🇧 ENGLISH:
 * - Declarative GoRouter setup with Auth Guard, persistent bottom navigation shell,
 *   and automatic screen-view analytics tracking.
 * ==============================================================================
 */

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/injection_container.dart';
import '../../core/services/analytics_navigator_observer.dart';
import '../../core/services/analytics_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/logger.dart';
import '../../features/auth/auth.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/onboarding/onboarding.dart';
import '../../features/settings/settings.dart';
import '../../features/shop/shop.dart';
import 'main_shell_page.dart';
import 'route_names.dart';

/// Lớp chuyển đổi Stream của BLoC thành [Listenable] để GoRouter tự động kích hoạt redirect khi State thay đổi.
class GoRouterRefreshStream extends ChangeNotifier {
  late final StreamSubscription<dynamic> _subscription;

  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
          (_) => notifyListeners(),
        );
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root_nav');

  /// Instance GoRouter được chia sẻ toàn cục để hỗ trợ điều hướng từ Service/Notification
  static late GoRouter router;

  /// Danh sách các route công khai (không bắt buộc đăng nhập)
  static final List<String> _publicRoutes = [
    RouteNames.onboarding,
    RouteNames.login,
    RouteNames.register,
    RouteNames.forgotPassword,
  ];

  static GoRouter createRouter(
    AuthBloc authBloc, {
    IAnalyticsService? analyticsService,
    ILocalStorage? localStorage,
  }) {
    final observers = <NavigatorObserver>[
      if (analyticsService != null)
        AnalyticsNavigatorObserver(analyticsService),
    ];

    router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RouteNames.home,
      debugLogDiagnostics: kDebugMode,
      observers: observers,
      refreshListenable: GoRouterRefreshStream(authBloc.stream),

      // =========================================================================
      // AUTH GUARD & REDIRECT LOGIC
      // =========================================================================
      redirect: (BuildContext context, GoRouterState state) async {
        var authState = authBloc.state;
        final currentPath = state.matchedLocation;
        final isPublicRoute = _publicRoutes.contains(currentPath);

        AppLogger.d(
          'Router Guard check: path=$currentPath, authStatus=${authState.status}',
          tag: 'ROUTER',
        );

        // Keep the requested location pending until startup has read the session.
        if (authState.status == AuthStatus.initial ||
            authState.status == AuthStatus.loading) {
          if (isPublicRoute || authState.user != null) return null;
          authState = await authBloc.stream.firstWhere(
            (s) =>
                s.status != AuthStatus.initial &&
                s.status != AuthStatus.loading,
            orElse: () => const AuthState(status: AuthStatus.unauthenticated),
          );
        }

        final bool isAuthenticated =
            authState.status == AuthStatus.authenticated;

        // 2. Người dùng CHƯA ĐĂNG NHẬP nhưng truy cập trang yêu cầu đăng nhập (Protected Route)
        if (!isAuthenticated && !isPublicRoute) {
          if (localStorage != null && localStorage.isFirstInstall()) {
            return RouteNames.onboarding;
          }
          AppLogger.w(
              'Unauthenticated access attempt to $currentPath -> Redirect to Login');
          return RouteNames.login;
        }

        // 3. Người dùng ĐÃ ĐĂNG NHẬP nhưng truy cập lại trang Login/Register
        if (isAuthenticated && isPublicRoute) {
          AppLogger.i('Authenticated user on public route -> Redirect to Home');
          return RouteNames.home;
        }

        // Không có chuyển hướng nào, cho phép điều hướng bình thường
        return null;
      },

      // =========================================================================
      // ROUTES DEFINITION
      // =========================================================================
      routes: [
        GoRoute(
          path: RouteNames.onboarding,
          name: 'onboarding',
          pageBuilder: (context, state) => _buildPageWithFadeTransition(
            state: state,
            child: const OnboardingPage(),
          ),
        ),
        GoRoute(
          path: RouteNames.login,
          name: 'login',
          pageBuilder: (context, state) => _buildPageWithFadeTransition(
            state: state,
            child: const LoginPage(),
          ),
        ),
        GoRoute(
          path: RouteNames.register,
          name: 'register',
          pageBuilder: (context, state) => _buildPageWithSlideTransition(
            state: state,
            child: const RegisterPage(),
          ),
        ),
        GoRoute(
          path: RouteNames.forgotPassword,
          name: 'forgotPassword',
          pageBuilder: (context, state) => _buildPageWithSlideTransition(
            state: state,
            child: const ForgotPasswordPage(),
          ),
        ),
        // Bottom Navigation Shell giữ nguyên trạng thái cho các tab chính
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShellPage(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RouteNames.home,
                  name: 'home',
                  builder: (context, state) => const HomePage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RouteNames.shop,
                  name: 'shop',
                  builder: (context, state) => const ShopCatalogPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RouteNames.cart,
                  name: 'cart',
                  builder: (context, state) => const CartPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: RouteNames.settings,
                  name: 'settings',
                  builder: (context, state) => const SettingsPage(),
                ),
              ],
            ),
          ],
        ),
        // Màn hình chi tiết mở trên root navigator (ẩn Bottom Navigation Bar)
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteNames.productDetail,
          name: 'productDetail',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            final product = state.extra;
            return _buildPageWithSlideTransition(
              state: state,
              child:
                  product is ProductEntity && product.id == id && product.id > 0
                      ? ProductDetailPage(product: product)
                      : id == null || id < 1
                          ? Scaffold(
                              appBar: AppBar(),
                              body: Center(
                                  child: Text('system.not_found_title'.tr())))
                          : BlocProvider<ShopBloc>(
                              key: ValueKey(id),
                              create: (_) => sl<ShopBloc>()
                                ..add(ShopProductDetailRequested(id)),
                              child: ProductDetailLoader(id: id),
                            ),
            );
          },
        ),
      ],

      // Trang hiển thị khi gặp lỗi không tìm thấy đường dẫn (404 Page)
      errorBuilder: (context, state) {
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: Text('system.not_found_title'.tr())),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${'system.not_found_message'.tr()}: ${state.uri}',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => context.go(RouteNames.home),
                    child: Text('system.back_home'.tr()),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return router;
  }

  /// Hiệu ứng Fade Transition mượt mà
  static CustomTransitionPage<void> _buildPageWithFadeTransition({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  /// Hiệu ứng Slide Transition từ phải sang trái
  static CustomTransitionPage<void> _buildPageWithSlideTransition({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;
        final tween =
            Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}
