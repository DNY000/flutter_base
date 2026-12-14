/*
 * ==============================================================================
 * [BiometricService] - Dịch Vụ Xác Thực Sinh Trắc Học (FaceID / TouchID / Vân Tay)
 *
 * 🇻🇳 TIẾNG VIỆT:
 * - Bọc package `local_auth` với cơ chế fail-closed an toàn (lỗi phần cứng/PlatformException -> false).
 *
 * 🇬🇧 ENGLISH:
 * - Fail-closed biometric authentication wrapper around `local_auth`.
 * ==============================================================================
 */

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../utils/logger.dart';

abstract class IBiometricService {
  Future<bool> isBiometricAvailable();
  Future<List<BiometricType>> getAvailableBiometrics();
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = true,
  });
}

class BiometricServiceImpl implements IBiometricService {
  final LocalAuthentication _localAuth;

  BiometricServiceImpl({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck && isSupported;
    } on PlatformException catch (e) {
      AppLogger.w('Không thể kiểm tra sinh trắc học: ${e.code}',
          tag: 'BIOMETRIC');
      return false;
    }
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      AppLogger.w('Không thể lấy danh sách sinh trắc học: ${e.code}',
          tag: 'BIOMETRIC');
      return const [];
    }
  }

  @override
  Future<bool> authenticate({
    required String localizedReason,
    bool biometricOnly = true,
  }) async {
    if (localizedReason.trim().isEmpty) {
      return false;
    }
    try {
      final available = await isBiometricAvailable();
      if (!available) return false;

      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: biometricOnly,
        ),
      );
    } on PlatformException catch (e) {
      AppLogger.w('Xác thực sinh trắc học thất bại (${e.code}): ${e.message}',
          tag: 'BIOMETRIC');
      return false;
    }
  }
}
