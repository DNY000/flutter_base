/*
 * ==============================================================================
 * [Main Entry Point] - Điểm Khởi Đầu Của Ứng Dụng Flutter Enterprise
 * 
 * 🇻🇳 TIẾNG VIỆT:
 * - Khởi tạo đầy đủ các nền tảng:
 *   1. Môi trường cấu hình (AppConfig Flavors: DEV, STAGING, PROD).
 *   2. Đa ngôn ngữ (EasyLocalization).
 *   3. Service Locator Dependency Injection (GetIt).
 *   4. Cấu hình động từ xa (Firebase Remote Config).
 *   5. Giám sát lỗi và Crashlytics toàn cục (CrashMonitoringService).
 *   6. Dịch vụ Thông báo (NotificationService - Foreground, Background, Kill App).
 * 
 * 🇬🇧 ENGLISH:
 * - Purpose: Main application entry point initializing configs, monitoring, i18n, DI, and notifications.
 * ==============================================================================
 */

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/di/injection_container.dart';
import 'core/services/crash_monitoring_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/remote_config_service.dart';
import 'core/storage/hive_storage.dart';
import 'core/utils/logger.dart';
import 'firebase_options.dart';

void main() async {
  final startup = Stopwatch()..start();
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Khởi tạo cấu hình môi trường từ --dart-define (mặc định DEV)
  const rawEnvironment = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'DEV',
  );
  const customBaseUrl = String.fromEnvironment('API_BASE_URL');
  final environment = AppConfig.parseEnvironment(rawEnvironment);
  final endpoint = Uri.tryParse(customBaseUrl);
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  if ((!kDebugMode || environment != Environment.dev) &&
      (endpoint == null ||
          endpoint.scheme != 'https' ||
          endpoint.host.isEmpty ||
          projectId.isEmpty ||
          (defaultTargetPlatform == TargetPlatform.iOS &&
              !RegExp(r'^[0-9]+$').hasMatch(AppConfig.appStoreId)))) {
    runApp(const MaterialApp(
        home: Scaffold(
            body: Center(
                child:
                    Text('Thiếu cấu hình môi trường. Xem docs/RELEASE.md.')))));
    return;
  }
  AppConfig.init(
    environment: environment,
    customBaseUrl: customBaseUrl.isNotEmpty ? customBaseUrl : null,
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    AppLogger.info(
        'Bootstrap to first frame: ${startup.elapsedMilliseconds}ms');
  });

  // 2. Khởi tạo Firebase Core
  try {
    await Firebase.initializeApp(
      options: projectId.isEmpty
          ? DefaultFirebaseOptions.currentPlatform
          : const FirebaseOptions(
              projectId: projectId,
              appId: String.fromEnvironment('FIREBASE_APP_ID'),
              apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
              messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
              storageBucket: String.fromEnvironment('FIREBASE_BUCKET'),
            ),
    );
    AppLogger.info('🔥 [FIREBASE] Khởi tạo Firebase Core thành công.');
  } catch (e) {
    AppLogger.error(
        '🔥 [FIREBASE] Lỗi khởi tạo Firebase Core (chưa có google-services.json hoặc mock): $e');
  }

  // 3. Khởi tạo đa ngôn ngữ
  await EasyLocalization.ensureInitialized();

  // 4. Khởi tạo toàn bộ Dependency Injection
  await initDependencies();

  // 5. Khởi tạo Hive CE Local Cache & Offline Storage
  try {
    await sl<IHiveStorage>().initialize();
  } catch (e) {
    AppLogger.error('Không thể khởi tạo HiveStorage: $e');
  }

  // 6. Lấy cấu hình động từ xa (Firebase Remote Config) đổ vào AppConfig
  try {
    await sl<IRemoteConfigService>().initialize();
  } catch (e) {
    AppLogger.error('Không thể tải Remote Config: $e');
  }

  // 7. Kích hoạt giám sát Crashlytics & Error Tracking toàn cục
  sl<ICrashMonitoringService>().initialize();

  // 8. Khởi tạo dịch vụ Notification
  try {
    await sl<INotificationService>().initialize();
  } catch (e) {
    AppLogger.error('Không thể khởi tạo NotificationService: $e');
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('vi'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('vi'),
      startLocale: const Locale('vi'),
      child: const MyApp(),
    ),
  );
}
