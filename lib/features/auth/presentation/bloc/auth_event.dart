import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {}

class AuthLoginSubmitted extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginSubmitted({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthRegisterSubmitted extends AuthEvent {
  final String name;
  final String email;
  final String password;

  const AuthRegisterSubmitted({
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [name, email, password];
}

/// Xóa vĩnh viễn tài khoản theo quy định App Store Guideline 5.1.1(v).
class AuthDeleteAccountRequested extends AuthEvent {}

/// Được phát ra tự động khi Refresh Token thất bại (401) ở tầng Network.
class AuthSessionExpired extends AuthEvent {}
