/*
 * ==============================================================================
 * [AppVersionChecker] - So Sánh Phiên Bản & Kiểm Tra Trạng Thái Khởi Động App
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - So sánh phiên bản Semantic Versioning (major.minor.patch, bỏ hậu tố +build/-pre).
 * - Đánh giá trạng thái chặn khởi động từ AppConfig (Maintenance Mode / Force Update).
 *
 * 🇬🇧 ENGLISH:
 * - Semantic version comparator and launch guard evaluator (maintenance / force update).
 * ==============================================================================
 */

import '../config/app_config.dart';

enum AppLaunchGuardStatus {
  ok,
  maintenance,
  forceUpdate,
}

class AppVersionChecker {
  AppVersionChecker._();

  /// So sánh 2 chuỗi SemVer `a` và `b`:
  /// - Trả về `< 0` nếu `a < b`
  /// - Trả về `0` nếu `a == b`
  /// - Trả về `> 0` nếu `a > b`
  static int compareVersions(String a, String b) {
    final partsA = _parseParts(a);
    final partsB = _parseParts(b);
    final maxLen =
        partsA.length > partsB.length ? partsA.length : partsB.length;

    for (var i = 0; i < maxLen; i++) {
      final valA = i < partsA.length ? partsA[i] : 0;
      final valB = i < partsB.length ? partsB[i] : 0;
      if (valA != valB) {
        return valA.compareTo(valB);
      }
    }
    return 0;
  }

  /// Trả về `true` nếu [currentVersion] nhỏ hơn [minVersion].
  static bool isUpdateRequired({
    required String currentVersion,
    required String minVersion,
  }) {
    if (currentVersion.trim().isEmpty || minVersion.trim().isEmpty) {
      return false;
    }
    return compareVersions(currentVersion, minVersion) < 0;
  }

  /// Đánh giá chế độ bảo trì / ép cập nhật từ [AppConfig].
  static AppLaunchGuardStatus evaluateGuard({
    required AppConfig config,
    required String currentVersion,
  }) {
    if (config.isMaintenanceMode) {
      return AppLaunchGuardStatus.maintenance;
    }
    if (config.isForceUpdateRequired &&
        isUpdateRequired(
          currentVersion: currentVersion,
          minVersion: config.minAppVersion,
        )) {
      return AppLaunchGuardStatus.forceUpdate;
    }
    return AppLaunchGuardStatus.ok;
  }

  static List<int> _parseParts(String version) {
    // Tách phần core trước dấu '+' (build number) hoặc '-' (prerelease)
    final core = version.trim().split(RegExp(r'[+\-]')).first;
    if (core.isEmpty) return const [0, 0, 0];
    return core
        .split('.')
        .map((segment) => int.tryParse(segment.trim()) ?? 0)
        .toList();
  }
}
