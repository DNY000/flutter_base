import 'package:base_project/core/config/app_config.dart';
import 'package:base_project/core/utils/app_version_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.parseEnvironment', () {
    test('nhận diện đúng DEV, STAGING, PROD (không phân biệt hoa thường)', () {
      expect(AppConfig.parseEnvironment('PROD'), Environment.prod);
      expect(AppConfig.parseEnvironment('production'), Environment.prod);
      expect(AppConfig.parseEnvironment('STAGING'), Environment.staging);
      expect(AppConfig.parseEnvironment('stg'), Environment.staging);
      expect(AppConfig.parseEnvironment('DEV'), Environment.dev);
    });

    test('trả về Environment.dev khi chuỗi rỗng hoặc không hợp lệ', () {
      expect(AppConfig.parseEnvironment(''), Environment.dev);
      expect(AppConfig.parseEnvironment('unknown_env'), Environment.dev);
    });
  });

  group('AppVersionChecker', () {
    test('so sánh chính xác SemVer chuẩn và phiên bản kèm +build/-pre', () {
      expect(AppVersionChecker.compareVersions('1.0.0', '1.0.0'), 0);
      expect(AppVersionChecker.compareVersions('1.0.0+12', '1.0.0+99'), 0);
      expect(AppVersionChecker.compareVersions('1.2.0', '1.10.0'), lessThan(0));
      expect(
          AppVersionChecker.compareVersions('2.0.0', '1.9.9'), greaterThan(0));
      expect(AppVersionChecker.compareVersions('1.2', '1.2.0'), 0);
    });

    test('isUpdateRequired xử lý đúng biên và chuỗi rỗng', () {
      expect(
        AppVersionChecker.isUpdateRequired(
          currentVersion: '1.0.0',
          minVersion: '1.0.1',
        ),
        isTrue,
      );
      expect(
        AppVersionChecker.isUpdateRequired(
          currentVersion: '1.0.1',
          minVersion: '1.0.1',
        ),
        isFalse,
      );
      expect(
        AppVersionChecker.isUpdateRequired(
          currentVersion: '',
          minVersion: '1.0.1',
        ),
        isFalse,
      );
    });

    test('evaluateGuard ưu tiên maintenance > forceUpdate > ok', () {
      final maintenanceConfig = AppConfig.defaultProd.copyWith(
        isMaintenanceMode: true,
        isForceUpdateRequired: true,
        minAppVersion: '2.0.0',
      );
      expect(
        AppVersionChecker.evaluateGuard(
          config: maintenanceConfig,
          currentVersion: '1.0.0',
        ),
        AppLaunchGuardStatus.maintenance,
      );

      final forceUpdateConfig = AppConfig.defaultProd.copyWith(
        isMaintenanceMode: false,
        isForceUpdateRequired: true,
        minAppVersion: '2.0.0',
      );
      expect(
        AppVersionChecker.evaluateGuard(
          config: forceUpdateConfig,
          currentVersion: '1.9.9',
        ),
        AppLaunchGuardStatus.forceUpdate,
      );

      expect(
        AppVersionChecker.evaluateGuard(
          config: forceUpdateConfig,
          currentVersion: '2.0.0',
        ),
        AppLaunchGuardStatus.ok,
      );
    });
  });
}
