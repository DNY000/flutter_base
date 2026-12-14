import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import 'auth_interceptor.dart';
import 'errors/exceptions.dart';

class DioClient {
  late final Dio _dio;
  final StreamController<void> _sessionExpiredController =
      StreamController<void>.broadcast();

  /// Luồng thông báo toàn cục khi phiên đăng nhập hết hạn (refresh token 401 thất bại).
  Stream<void> get onSessionExpired => _sessionExpiredController.stream;

  DioClient({required ISecureStorage secureStorage, Dio? dio}) {
    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: AppConfig.instance.apiBaseUrl,
            connectTimeout:
                Duration(seconds: AppConfig.instance.apiTimeoutSeconds),
            receiveTimeout:
                Duration(seconds: AppConfig.instance.apiTimeoutSeconds),
            sendTimeout:
                Duration(seconds: AppConfig.instance.apiTimeoutSeconds),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        );

    // Interceptor: Auth & Token Refresh
    _dio.interceptors.add(
      AuthInterceptor(
        secureStorage: secureStorage,
        dio: _dio,
        onSessionExpired: () {
          if (!_sessionExpiredController.isClosed) {
            _sessionExpiredController.add(null);
          }
        },
      ),
    );

    // Interceptor: Logger (Chỉ bật khi Debug, tắt requestHeader để bảo vệ Bearer Token)
    if (kDebugMode) {
      _dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          requestBody: false,
          responseBody: false,
          responseHeader: false,
          error: true,
          compact: true,
          maxWidth: 90,
        ),
      );
    }
  }

  Dio get instance => _dio;
  Dio get dio => _dio;

  Future<void> dispose() async {
    await _sessionExpiredController.close();
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Response<T>> uploadFile<T>(
    String path, {
    required File file,
    required String fileKey,
    Map<String, dynamic>? extraData,
    ProgressCallback? onSendProgress,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final formData = FormData.fromMap({
        ...?extraData,
        fileKey: await MultipartFile.fromFile(file.path, filename: fileName),
      });

      return await _dio.post<T>(
        path,
        data: formData,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Exception _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException(
            'Kết nối quá thời gian chờ. Vui lòng kiểm tra lại mạng.');

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;

        String errorMessage = 'Đã xảy ra lỗi từ máy chủ.';
        if (responseData is Map) {
          errorMessage = responseData['message']?.toString() ??
              responseData['error']?.toString() ??
              errorMessage;
        } else if (responseData is String &&
            responseData.isNotEmpty &&
            responseData.length < 200) {
          errorMessage = responseData;
        }

        if (statusCode == 401) {
          return UnauthorizedException(errorMessage);
        }

        return ServerException(
          message: errorMessage,
          statusCode: statusCode,
          errorData: responseData,
        );

      case DioExceptionType.cancel:
        return const ServerException(message: 'Yêu cầu đã bị hủy bỏ.');

      default:
        return ServerException(
          message: error.message ?? 'Đã xảy ra lỗi không xác định.',
        );
    }
  }
}
