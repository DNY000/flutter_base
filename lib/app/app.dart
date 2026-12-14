/*
 * ==============================================================================
 * [MyApp] - Root Application Widget
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Tích hợp đầy đủ:
 *   1. ScreenUtilInit (Figma 375x812 responsive scaling)
 *   2. MultiBlocProvider (AuthBloc, AppSettingsCubit, CartBloc, ShopBloc)
 *   3. Session Expired listener (DioClient 401 -> AuthSessionExpired -> /login)
 *   4. DeepLinkService listener (App Links / Universal Links -> GoRouter)
 *   5. Global OfflineBanner + Maintenance / Force Update Launch Guard
 *   6. MaterialApp.router với ThemeMode động & AnalyticsNavigatorObserver
 *
 * 🇬🇧 ENGLISH:
 * - Root widget wiring responsive layout, global BLoCs, session expiration guard,
 *   deep links, offline banner, maintenance/force-update gate, and GoRouter.
 * ==============================================================================
 */

import 'dart:async';

import 'package:base_project/features/shop/presentation/bloc/cart_bloc.dart';
import 'package:base_project/features/shop/presentation/bloc/cart_event.dart';
import 'package:base_project/features/shop/presentation/bloc/shop_bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/di/injection_container.dart';
import '../core/network/dio_client.dart';
import '../core/network/network_info.dart';
import '../core/services/analytics_service.dart';
import '../core/services/app_review_service.dart';
import '../core/services/deep_link_service.dart';
import '../core/services/device_info_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/remote_config_service.dart';
import '../core/storage/local_storage.dart';
import '../core/utils/app_version_checker.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/auth_event.dart';
import '../features/auth/presentation/bloc/auth_state.dart';
import '../shared/widgets/feedback/offline_banner.dart';
import '../shared/widgets/states/app_maintenance_view.dart';
import 'constants/app_constants.dart';
import 'cubit/app_settings_cubit.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthBloc _authBloc;
  late final GoRouter _router;
  StreamSubscription<AuthState>? _authSub;
  StreamSubscription<void>? _sessionExpiredSub;
  StreamSubscription<void>? _configSub;
  AppLaunchGuardStatus? _guardStatus;

  @override
  void initState() {
    super.initState();
    // 1. Khởi tạo AuthBloc và kiểm tra phiên đăng nhập đã lưu
    _authBloc = sl<AuthBloc>();
    _authSub = _authBloc.stream.listen((state) {
      if (state.status == AuthStatus.unauthenticated) {
        sl<CartBloc>().add(CartCleared());
      }
    });
    _authBloc.add(AuthCheckRequested());

    // 2. Khởi tạo Router kèm Auth Guard + Analytics Screen Tracking + Onboarding check
    _router = AppRouter.createRouter(
      _authBloc,
      analyticsService: sl<IAnalyticsService>(),
      localStorage: sl<ILocalStorage>(),
    );

    // 3. Tự động đăng xuất khi Refresh Token 401 thất bại ở tầng Network
    _sessionExpiredSub = sl<DioClient>().onSessionExpired.listen((_) {
      _authBloc.add(AuthSessionExpired());
    });

    // 4. Kiểm tra Maintenance Mode / Force Update & Deep Links + Notification Cold Start
    final remote = sl<IRemoteConfigService>();
    _configSub =
        remote.changes.listen((_) => unawaited(_evaluateLaunchGuard()));
    unawaited(_evaluateLaunchGuard());
    unawaited(remote.fetchAndActivate());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      sl<INotificationService>().handlePendingNotificationAfterLaunch();
      unawaited(
        sl<IDeepLinkService>().initialize(
          onRouteResolved: (route) {
            unawaited(_router.push(route));
          },
        ),
      );
    });
  }

  Future<void> _evaluateLaunchGuard() async {
    final metadata = await sl<IDeviceInfoService>().getMetadata();
    final status = AppVersionChecker.evaluateGuard(
      config: AppConfig.instance,
      currentVersion: metadata.appVersion,
    );
    if (!mounted) return;
    setState(() => _guardStatus = status);
  }

  Future<void> _retryMaintenanceCheck() async {
    await sl<IRemoteConfigService>().fetchAndActivate();
  }

  @override
  void dispose() {
    unawaited(_configSub?.cancel());
    unawaited(_authSub?.cancel());
    unawaited(_sessionExpiredSub?.cancel());
    unawaited(sl<IDeepLinkService>().dispose());
    _router.dispose();
    unawaited(_authBloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(
        AppConstants.designWidth,
        AppConstants.designHeight,
      ),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: _authBloc),
            BlocProvider<AppSettingsCubit>.value(value: sl<AppSettingsCubit>()),
            BlocProvider<CartBloc>.value(value: sl<CartBloc>()),
            BlocProvider<ShopBloc>(create: (_) => sl<ShopBloc>()),
          ],
          child: BlocBuilder<AppSettingsCubit, AppSettingsState>(
            builder: (context, settingsState) {
              return MaterialApp.router(
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                // Cấu hình đa ngôn ngữ (Localization)
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                // Cấu hình Theme động (System / Light / Dark)
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: settingsState.themeMode,
                // Cấu hình Router (GoRouter with Auth Guard & Bottom Nav Shell)
                routerConfig: _router,
                builder: (context, routerChild) {
                  if (_guardStatus == null) return const SizedBox.shrink();
                  if (_guardStatus != AppLaunchGuardStatus.ok) {
                    return AppMaintenanceView(
                      status: _guardStatus!,
                      message: _guardStatus == AppLaunchGuardStatus.maintenance
                          ? AppConfig.instance.maintenanceMessage
                          : null,
                      supportHotline: AppConfig.instance.supportHotline,
                      onPrimaryAction:
                          _guardStatus == AppLaunchGuardStatus.forceUpdate
                              ? () => unawaited(
                                    sl<IAppReviewService>().openStoreListing(),
                                  )
                              : () => unawaited(_retryMaintenanceCheck()),
                    );
                  }
                  return OfflineBanner(
                    networkInfo: sl<INetworkInfo>(),
                    child: routerChild ?? const SizedBox.shrink(),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
