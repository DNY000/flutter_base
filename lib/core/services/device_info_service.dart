/*
 * ==============================================================================
 * [DeviceInfoService] - Thông Tin Phiên Bản Ứng Dụng & Thiết Bị
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Tổng hợp thông tin app (`package_info_plus`) và thiết bị (`device_info_plus`)
 *   dùng cho kiểm tra Force Update, header API và metadata Crashlytics.
 *
 * 🇬🇧 ENGLISH:
 * - Aggregates app package version and OS/device metadata safely across platforms.
 * ==============================================================================
 */

import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../utils/logger.dart';

class AppDeviceMetadata extends Equatable {
  final String appName;
  final String packageName;
  final String appVersion;
  final String buildNumber;
  final String platform;
  final String osVersion;
  final String deviceModel;

  const AppDeviceMetadata({
    required this.appName,
    required this.packageName,
    required this.appVersion,
    required this.buildNumber,
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
  });

  String get fullVersion => '$appVersion+$buildNumber';

  @override
  List<Object?> get props => [
        appName,
        packageName,
        appVersion,
        buildNumber,
        platform,
        osVersion,
        deviceModel,
      ];
}

abstract class IDeviceInfoService {
  Future<AppDeviceMetadata> getMetadata();
}

class DeviceInfoServiceImpl implements IDeviceInfoService {
  final DeviceInfoPlugin _deviceInfo;
  AppDeviceMetadata? _cached;

  DeviceInfoServiceImpl({DeviceInfoPlugin? deviceInfo})
      : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  @override
  Future<AppDeviceMetadata> getMetadata() async {
    if (_cached != null) return _cached!;

    String appName = 'Base Project';
    String packageName = 'com.example.base_project';
    String appVersion = '1.0.0';
    String buildNumber = '1';

    try {
      final pkg = await PackageInfo.fromPlatform();
      appName = pkg.appName;
      packageName = pkg.packageName;
      appVersion = pkg.version;
      buildNumber = pkg.buildNumber;
    } catch (e) {
      AppLogger.w('Không thể đọc PackageInfo: $e', tag: 'DEVICE_INFO');
    }

    String platform = 'unknown';
    String osVersion = 'unknown';
    String deviceModel = 'unknown';

    try {
      if (kIsWeb) {
        final web = await _deviceInfo.webBrowserInfo;
        platform = 'web';
        osVersion = web.platform ?? 'web';
        deviceModel = web.browserName.name;
      } else if (Platform.isAndroid) {
        final android = await _deviceInfo.androidInfo;
        platform = 'android';
        osVersion =
            'Android ${android.version.release} (SDK ${android.version.sdkInt})';
        deviceModel = '${android.manufacturer} ${android.model}'.trim();
      } else if (Platform.isIOS) {
        final ios = await _deviceInfo.iosInfo;
        platform = 'ios';
        osVersion = '${ios.systemName} ${ios.systemVersion}';
        deviceModel = ios.utsname.machine;
      } else {
        platform = Platform.operatingSystem;
        osVersion = Platform.operatingSystemVersion;
      }
    } catch (e) {
      AppLogger.w('Không thể đọc DeviceInfo: $e', tag: 'DEVICE_INFO');
    }

    _cached = AppDeviceMetadata(
      appName: appName,
      packageName: packageName,
      appVersion: appVersion,
      buildNumber: buildNumber,
      platform: platform,
      osVersion: osVersion,
      deviceModel: deviceModel,
    );
    return _cached!;
  }
}
