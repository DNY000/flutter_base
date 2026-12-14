import 'package:base_project/core/network/errors/exceptions.dart';
import 'package:base_project/core/network/errors/failures.dart';
import 'package:base_project/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:base_project/features/auth/domain/entities/user_entity.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_helper.dart';
import '../../../helpers/test_fixtures.dart';

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource mockRemoteDataSource;
  late MockAuthLocalDataSource mockLocalDataSource;
  late MockNetworkInfo mockNetworkInfo;

  setUpAll(() {
    registerFallbackValue(TestFixtures.testUserModel);
  });

  setUp(() {
    mockRemoteDataSource = MockAuthRemoteDataSource();
    mockLocalDataSource = MockAuthLocalDataSource();
    mockNetworkInfo = MockNetworkInfo();

    repository = AuthRepositoryImpl(
      remoteDataSource: mockRemoteDataSource,
      localDataSource: mockLocalDataSource,
      networkInfo: mockNetworkInfo,
    );
  });

  group('AuthRepositoryImpl - login', () {
    test(
        'nên trả về Right(UserEntity) và lưu cache khi có mạng và đăng nhập thành công',
        () async {
      when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
      when(() => mockRemoteDataSource.login(
            email: TestFixtures.testEmail,
            password: TestFixtures.testPassword,
          )).thenAnswer((_) async => (
            user: TestFixtures.testUserModel,
            accessToken: TestFixtures.testAccessToken,
            refreshToken: TestFixtures.testRefreshToken,
          ));
      when(() => mockLocalDataSource.saveTokens(
            accessToken: any(named: 'accessToken'),
            refreshToken: any(named: 'refreshToken'),
          )).thenAnswer((_) async => {});
      when(() => mockLocalDataSource.saveUser(any()))
          .thenAnswer((_) async => {});

      final result = await repository.login(
        email: TestFixtures.testEmail,
        password: TestFixtures.testPassword,
      );

      expect(
          result, const Right<Failure, UserEntity>(TestFixtures.testUserModel));
      verify(() => mockRemoteDataSource.login(
            email: TestFixtures.testEmail,
            password: TestFixtures.testPassword,
          )).called(1);
      verify(() => mockLocalDataSource.saveTokens(
            accessToken: TestFixtures.testAccessToken,
            refreshToken: TestFixtures.testRefreshToken,
          )).called(1);
      verify(() => mockLocalDataSource.saveUser(TestFixtures.testUserModel))
          .called(1);
    });

    test('nên trả về Left(NetworkFailure) khi thiết bị mất kết nối mạng',
        () async {
      when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => false);

      final result = await repository.login(
        email: TestFixtures.testEmail,
        password: TestFixtures.testPassword,
      );

      expect(result, const Left<Failure, UserEntity>(NetworkFailure()));
      verifyNever(() => mockRemoteDataSource.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ));
    });

    test('nên trả về Left(UnauthorizedFailure) khi server báo sai thông tin',
        () async {
      when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
      when(() => mockRemoteDataSource.login(
            email: TestFixtures.testEmail,
            password: TestFixtures.testPassword,
          )).thenThrow(const UnauthorizedException('Mật khẩu không chính xác'));

      final result = await repository.login(
        email: TestFixtures.testEmail,
        password: TestFixtures.testPassword,
      );

      expect(
        result,
        const Left<Failure, UserEntity>(
            UnauthorizedFailure(message: 'Mật khẩu không chính xác')),
      );
    });

    test(
        'nên trả về Left(ServerFailure) khi RemoteDataSource ném ServerException',
        () async {
      when(() => mockNetworkInfo.isConnected).thenAnswer((_) async => true);
      when(() => mockRemoteDataSource.login(
                email: TestFixtures.testEmail,
                password: TestFixtures.testPassword,
              ))
          .thenThrow(const ServerException(
              message: 'Internal Server Error', statusCode: 500));

      final result = await repository.login(
        email: TestFixtures.testEmail,
        password: TestFixtures.testPassword,
      );

      expect(
        result,
        const Left<Failure, UserEntity>(
          ServerFailure(message: 'Internal Server Error', statusCode: 500),
        ),
      );
    });
  });

  group('AuthRepositoryImpl - logout', () {
    test('nên gọi remote logout và xóa local auth data', () async {
      when(() => mockRemoteDataSource.logout()).thenAnswer((_) async => {});
      when(() => mockLocalDataSource.clearAuthData())
          .thenAnswer((_) async => {});

      final result = await repository.logout();

      expect(result, const Right<Failure, void>(null));
      verify(() => mockRemoteDataSource.logout()).called(1);
      verify(() => mockLocalDataSource.clearAuthData()).called(1);
    });
  });

  group('AuthRepositoryImpl - isAuthenticated & getCachedUser', () {
    test('a real backend rejects a cached demo session', () async {
      when(() => mockLocalDataSource.getAccessToken())
          .thenAnswer((_) async => 'mock_jwt_access_token_xyz');
      expect(await repository.isAuthenticated(), isFalse);
    });
    test('isAuthenticated trả về true khi token tồn tại và không rỗng',
        () async {
      when(() => mockLocalDataSource.getAccessToken())
          .thenAnswer((_) async => 'valid_token');

      final result = await repository.isAuthenticated();

      expect(result, isTrue);
    });

    test('isAuthenticated trả về false khi token null hoặc rỗng', () async {
      when(() => mockLocalDataSource.getAccessToken())
          .thenAnswer((_) async => null);

      final result = await repository.isAuthenticated();

      expect(result, isFalse);
    });

    test('getCachedUser trả về user từ local storage', () async {
      when(() => mockLocalDataSource.getCachedUser())
          .thenAnswer((_) async => TestFixtures.testUserModel);

      final result = await repository.getCachedUser();

      expect(result,
          const Right<Failure, UserEntity?>(TestFixtures.testUserModel));
    });
  });
}
