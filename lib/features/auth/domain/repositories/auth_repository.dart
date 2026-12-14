import 'package:dartz/dartz.dart';
import '../../../../core/network/errors/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> register({
    required String name,
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> forgotPassword({
    required String email,
  });

  Future<Either<Failure, void>> deleteAccount();

  Future<Either<Failure, void>> logout();

  Future<Either<Failure, UserEntity?>> getCachedUser();

  Future<bool> isAuthenticated();
}
