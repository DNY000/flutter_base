import 'package:base_project/core/services/biometric_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalAuthentication extends Mock implements LocalAuthentication {}

void main() {
  setUpAll(() {
    registerFallbackValue(const AuthenticationOptions());
  });

  group('BiometricServiceImpl', () {
    late _MockLocalAuthentication mockAuth;
    late BiometricServiceImpl service;

    setUp(() {
      mockAuth = _MockLocalAuthentication();
      service = BiometricServiceImpl(localAuth: mockAuth);
    });

    test('trả về true khi thiết bị hỗ trợ và xác thực thành công', () async {
      when(() => mockAuth.canCheckBiometrics).thenAnswer((_) async => true);
      when(() => mockAuth.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => mockAuth.authenticate(
          localizedReason: any(named: 'localizedReason'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => true);

      final result = await service.authenticate(
        localizedReason: 'Xác thực vân tay',
      );
      expect(result, isTrue);
    });

    test('từ chối khi localizedReason rỗng', () async {
      final result = await service.authenticate(localizedReason: '   ');
      expect(result, isFalse);
      verifyNever(() => mockAuth.canCheckBiometrics);
    });

    test('fail-closed trả về false khi PlatformException xảy ra', () async {
      when(() => mockAuth.canCheckBiometrics)
          .thenThrow(PlatformException(code: 'NotAvailable'));

      final available = await service.isBiometricAvailable();
      final authed = await service.authenticate(localizedReason: 'Unlock');

      expect(available, isFalse);
      expect(authed, isFalse);
    });
  });
}
