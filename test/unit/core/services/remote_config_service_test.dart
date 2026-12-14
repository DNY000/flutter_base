/*
 * ==============================================================================
 * [RemoteConfig & AppConfig Test] - Kiểm Thử Cấu Hình Toàn Cục & Remote Config
 * ==============================================================================
 */

import 'dart:async';

import 'package:base_project/core/config/app_config.dart';
import 'package:base_project/core/services/remote_config_service.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mocktail/mocktail.dart';

class _Remote extends Mock implements FirebaseRemoteConfig {}

class _Update extends Mock implements RemoteConfigUpdate {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RemoteConfigServiceImpl remoteConfigService;

  setUp(() {
    AppConfig.init(environment: Environment.dev);
    remoteConfigService = RemoteConfigServiceImpl(isDebug: true);
  });

  tearDown(() => remoteConfigService.dispose());

  test('only local DEV can use demo sign in', () {
    expect(AppConfig.defaultDev.useDemoAuth, isTrue);
    expect(
        AppConfig.defaultDev
            .copyWith(apiBaseUrl: 'https://localhost')
            .useDemoAuth,
        isFalse);
    expect(AppConfig.defaultStaging.useDemoAuth, isFalse);
    expect(AppConfig.defaultProd.useDemoAuth, isFalse);
  });

  test('reads cached flags first and publishes live updates', () async {
    final rc = _Remote();
    final updates = StreamController<RemoteConfigUpdate>();
    addTearDown(updates.close);
    registerFallbackValue(RemoteConfigSettings(
        fetchTimeout: Duration.zero, minimumFetchInterval: Duration.zero));
    when(() => rc.setConfigSettings(any())).thenAnswer((_) async {});
    when(() => rc.setDefaults(any())).thenAnswer((_) async {});
    when(() => rc.ensureInitialized()).thenAnswer((_) async {});
    when(() => rc.getString(any())).thenReturn('');
    when(() => rc.getBool(any())).thenReturn(false);
    when(() => rc.getInt(any())).thenReturn(0);
    when(() => rc.onConfigUpdated).thenAnswer((_) => updates.stream);
    when(() => rc.activate()).thenAnswer((_) async => true);
    final service = RemoteConfigServiceImpl(remoteConfig: rc);
    addTearDown(service.dispose);
    await service.initialize();
    verifyNever(() => rc.fetchAndActivate());
    expect(AppConfig.instance.isMaintenanceMode, isFalse);
    when(() => rc.getBool('is_maintenance_mode')).thenReturn(true);
    final event = service.changes.first.timeout(const Duration(seconds: 2));
    updates.add(_Update());
    await event;
    expect(AppConfig.instance.isMaintenanceMode, isTrue);
  });
  group('AppConfig & RemoteConfigService', () {
    test('RemoteConfigServiceImpl khởi tạo thành công', () {
      expect(remoteConfigService, isNotNull);
    });

    test('AppConfig chứa đầy đủ các thuộc tính môi trường và remote config',
        () {
      final config = AppConfig.instance;

      expect(config.environment, Environment.dev);
      expect(config.appName, 'Base App [DEV]');
      expect(config.minAppVersion, '1.0.0');
      expect(config.isForceUpdateRequired, isFalse);
      expect(config.isMaintenanceMode, isFalse);
      expect(config.maintenanceMessage.isNotEmpty, isTrue);
      expect(config.supportHotline, '1900 6868');
      expect(config.apiTimeoutSeconds, 30);
      expect(config.enablePromoBanner, isTrue);
    });

    test('toDefaultsMap tạo đúng map cấu hình cho Firebase setDefaults', () {
      final map = AppConfig.instance.toDefaultsMap();

      expect(map['app_environment'], 'dev');
      expect(map['min_app_version'], '1.0.0');
      expect(map['force_update_required'], isFalse);
      expect(map['is_maintenance_mode'], isFalse);
    });
  });
}
