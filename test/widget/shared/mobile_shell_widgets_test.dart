import 'dart:async';

import 'package:base_project/app/theme/app_theme.dart';
import 'package:base_project/app/theme/app_tokens.dart';
import 'package:base_project/core/network/network_info.dart';
import 'package:base_project/core/utils/app_version_checker.dart';
import 'package:base_project/shared/widgets/feedback/offline_banner.dart';
import 'package:base_project/shared/widgets/states/app_maintenance_view.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';

class _TestNetworkInfo implements INetworkInfo {
  final StreamController<List<ConnectivityResult>> controller =
      StreamController<List<ConnectivityResult>>.broadcast();
  bool currentConnected;
  _TestNetworkInfo({this.currentConnected = true});
  @override
  Future<bool> get isConnected async => currentConnected;
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      controller.stream;
  void emitConnected(bool connected) {
    currentConnected = connected;
    controller
        .add(connected ? [ConnectivityResult.wifi] : [ConnectivityResult.none]);
  }

  Future<void> dispose() => controller.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initTranslations);
  group('OfflineBanner Widget Test', () {
    testWidgets('hiện banner khi mất mạng và ẩn khi có mạng trở lại',
        (tester) async {
      final networkInfo = _TestNetworkInfo(currentConnected: true);
      addTearDown(networkInfo.dispose);

      await tester.pumpWidget(
        localizedApp(
          home: OfflineBanner(
            networkInfo: networkInfo,
            child: const Scaffold(body: Text('Main Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
      expect(find.text('Main Content'), findsOneWidget);

      networkInfo.emitConnected(false);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);

      networkInfo.emitConnected(true);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.wifi_off_rounded), findsNothing);
    });
  });

  group('AppMaintenanceView Widget Test', () {
    testWidgets('hiển thị màn hình bảo trì kèm hotline và kích hoạt retry',
        (tester) async {
      var retried = false;

      await tester.pumpWidget(
        localizedApp(
          home: AppMaintenanceView(
            status: AppLaunchGuardStatus.maintenance,
            message: 'Bảo trì lúc 23:00',
            supportHotline: '1900 6868',
            onPrimaryAction: () => retried = true,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.construction_rounded), findsOneWidget);
      expect(find.text('Bảo trì lúc 23:00'), findsOneWidget);
      expect(find.textContaining('1900 6868'), findsOneWidget);

      await tester.tap(find.byType(FilledButton));
      expect(retried, isTrue);
    });

    testWidgets('hiển thị màn hình bắt buộc cập nhật và kích hoạt action',
        (tester) async {
      var updated = false;

      await tester.pumpWidget(
        localizedApp(
          home: AppMaintenanceView(
            status: AppLaunchGuardStatus.forceUpdate,
            onPrimaryAction: () => updated = true,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Cập nhật ngay'), findsOneWidget);
      expect(find.byIcon(Icons.system_update_rounded), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(updated, isTrue);
    });
  });

  group('AppTokens ThemeExtension', () {
    testWidgets('context.tokens trả đúng light/dark tokens từ AppTheme',
        (tester) async {
      late AppTokens capturedLight;
      late AppTokens capturedDark;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
              builder: (context) {
                capturedLight = context.tokens;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, _) => MaterialApp(
            theme: AppTheme.darkTheme,
            themeAnimationDuration: Duration.zero,
            home: Builder(
              builder: (context) {
                capturedDark = context.tokens;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedLight.surfaceElevated, AppTokens.light.surfaceElevated);
      expect(capturedDark.surfaceElevated, AppTokens.dark.surfaceElevated);
      expect(capturedLight.spaceMd, 16);
    });
  });
}
