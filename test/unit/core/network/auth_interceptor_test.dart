import 'package:base_project/core/network/api_endpoints.dart';
import 'package:base_project/core/network/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_helper.dart';

class _TestErrorHandler extends ErrorInterceptorHandler {
  DioException? forwardedError;

  @override
  void next(DioException err) {
    forwardedError = err;
  }
}

void main() {
  group('AuthInterceptor Session Expiry', () {
    late MockSecureStorage mockSecureStorage;
    late Dio dio;

    setUp(() {
      mockSecureStorage = MockSecureStorage();
      dio = Dio();
    });

    test('xóa secure storage và gọi onSessionExpired khi 401 trên route bảo vệ',
        () async {
      var sessionExpiredCalled = false;
      when(() => mockSecureStorage.getRefreshToken())
          .thenAnswer((_) async => null);
      when(() => mockSecureStorage.clearAll()).thenAnswer((_) async {});

      final interceptor = AuthInterceptor(
        secureStorage: mockSecureStorage,
        dio: dio,
        onSessionExpired: () => sessionExpiredCalled = true,
      );

      final requestOptions = RequestOptions(path: ApiEndpoints.profile);
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
        type: DioExceptionType.badResponse,
      );

      final handler = _TestErrorHandler();
      await interceptor.onError(error, handler);

      expect(handler.forwardedError, same(error));
      expect(sessionExpiredCalled, isTrue);
      verify(() => mockSecureStorage.clearAll()).called(1);
    });

    test('không gọi onSessionExpired khi 401 xảy ra tại endpoint public login',
        () async {
      var sessionExpiredCalled = false;

      final interceptor = AuthInterceptor(
        secureStorage: mockSecureStorage,
        dio: dio,
        onSessionExpired: () => sessionExpiredCalled = true,
      );

      final requestOptions = RequestOptions(path: ApiEndpoints.login);
      final error = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
        type: DioExceptionType.badResponse,
      );

      final handler = _TestErrorHandler();
      await interceptor.onError(error, handler);

      expect(handler.forwardedError, same(error));
      expect(sessionExpiredCalled, isFalse);
      verifyNever(() => mockSecureStorage.clearAll());
    });
  });
}
