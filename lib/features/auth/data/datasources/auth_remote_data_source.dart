import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/errors/exceptions.dart';
import '../../../../core/utils/logger.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<({UserModel user, String accessToken, String refreshToken})> login({
    required String email,
    required String password,
  });

  Future<({UserModel user, String accessToken, String refreshToken})> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> forgotPassword({required String email});

  Future<void> deleteAccount();

  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient _dioClient;

  AuthRemoteDataSourceImpl(this._dioClient);

  Future<({UserModel user, String accessToken, String refreshToken})>
      _authenticate(String endpoint, Map<String, String> fields) async {
    final response =
        await _dioClient.post<Map<String, dynamic>>(endpoint, data: fields);
    final body = response.data;
    _checkResult(body);
    final data = body?['data'] ?? body;
    if (data
        case {
          'user': final Map<String, dynamic> user,
          'accessToken': final String access,
          'refreshToken': final String refresh,
        }) {
      final model = UserModel.fromJson(user);
      if (model.id.trim().isNotEmpty &&
          model.email.trim().isNotEmpty &&
          access.trim().isNotEmpty &&
          refresh.trim().isNotEmpty) {
        return (user: model, accessToken: access, refreshToken: refresh);
      }
    }
    throw const ServerException(message: 'Phản hồi xác thực không hợp lệ.');
  }

  void _checkResult(Object? body) {
    if (body case {'success': false}) {
      throw const ServerException(message: 'Máy chủ từ chối yêu cầu.');
    }
  }

  @override
  Future<({UserModel user, String accessToken, String refreshToken})> login({
    required String email,
    required String password,
  }) =>
      _authenticate(
          ApiEndpoints.login, {'email': email.trim(), 'password': password});

  @override
  Future<({UserModel user, String accessToken, String refreshToken})> register({
    required String name,
    required String email,
    required String password,
  }) =>
      _authenticate(ApiEndpoints.register,
          {'name': name.trim(), 'email': email.trim(), 'password': password});

  @override
  Future<void> forgotPassword({required String email}) async {
    final response = await _dioClient.post<dynamic>(ApiEndpoints.forgotPassword,
        data: {'email': email.trim()});
    _checkResult(response.data);
  }

  @override
  Future<void> deleteAccount() async {
    final response =
        await _dioClient.delete<dynamic>(ApiEndpoints.deleteAccount);
    _checkResult(response.data);
  }

  @override
  Future<void> logout() async {
    try {
      await _dioClient.post<dynamic>(ApiEndpoints.logout);
    } catch (e) {
      AppLogger.w(
          'Remote logout failed (proceeding to clear local session): $e');
    }
  }
}

/// Local demo for debug builds without a configured API.
class DemoAuthRemoteDataSource implements AuthRemoteDataSource {
  @override
  Future<({UserModel user, String accessToken, String refreshToken})> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));

    if (password == 'error123') {
      throw const UnauthorizedException(
          'Tài khoản hoặc mật khẩu không chính xác');
    }

    final mockUser = UserModel(
      id: 'usr_001',
      email: email,
      name: email.split('@').first.toUpperCase(),
      avatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde',
      phoneNumber: '+84987654321',
    );

    return (
      user: mockUser,
      accessToken: 'mock_jwt_access_token_xyz',
      refreshToken: 'mock_jwt_refresh_token_abc',
    );
  }

  @override
  Future<({UserModel user, String accessToken, String refreshToken})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final user = UserModel(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      name: name.trim(),
    );
    return (
      user: user,
      accessToken: 'mock_jwt_access_token_registered',
      refreshToken: 'mock_jwt_refresh_token_registered',
    );
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    AppLogger.i('Password reset request sent', tag: 'AUTH');
  }

  @override
  Future<void> deleteAccount() async {}
  @override
  Future<void> logout() async {}
}
