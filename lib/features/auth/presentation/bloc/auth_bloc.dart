import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _loginUseCase;
  final AuthRepository _authRepository;

  AuthBloc({
    required LoginUseCase loginUseCase,
    required AuthRepository authRepository,
  })  : _loginUseCase = loginUseCase,
        _authRepository = authRepository,
        super(const AuthState()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSubmitted>(_onAuthLoginSubmitted);
    on<AuthRegisterSubmitted>(_onAuthRegisterSubmitted);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthDeleteAccountRequested>(_onAuthDeleteAccountRequested);
    on<AuthSessionExpired>(_onAuthSessionExpired);
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(AuthState(status: AuthStatus.loading, user: state.user));
    const signedOut = AuthState(status: AuthStatus.unauthenticated);
    try {
      final hasSession = await _authRepository.isAuthenticated();
      if (state.status != AuthStatus.loading) return;
      if (!hasSession) {
        emit(signedOut);
        return;
      }
      final cached = await _authRepository.getCachedUser();
      if (state.status != AuthStatus.loading) return;
      final user = cached.fold((_) => null, (user) => user);
      emit(user == null
          ? signedOut
          : AuthState(status: AuthStatus.authenticated, user: user));
    } on Exception {
      if (state.status == AuthStatus.loading) emit(signedOut);
    }
  }

  Future<void> _onAuthLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(AuthState(status: AuthStatus.loading, user: state.user));

    final result = await _loginUseCase(
      LoginParams(email: event.email, password: event.password),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: AuthStatus.failure,
        errorMessage: failure.message,
      )),
      (user) => emit(state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
      )),
    );
  }

  Future<void> _onAuthRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(AuthState(status: AuthStatus.loading, user: state.user));

    final result = await _authRepository.register(
      name: event.name,
      email: event.email,
      password: event.password,
    );

    result.fold(
      (failure) => emit(state.copyWith(
        status: AuthStatus.failure,
        errorMessage: failure.message,
      )),
      (user) => emit(state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
      )),
    );
  }

  Future<void> _onAuthDeleteAccountRequested(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(AuthState(status: AuthStatus.loading, user: state.user));
    final result = await _authRepository.deleteAccount();
    if (state.status != AuthStatus.loading) return;
    result.fold(
      (failure) => emit(state.copyWith(
        status:
            state.user == null ? AuthStatus.failure : AuthStatus.authenticated,
        errorMessage: failure.message,
      )),
      (_) => emit(const AuthState(
        status: AuthStatus.unauthenticated,
      )),
    );
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status == AuthStatus.loading) return;
    emit(AuthState(status: AuthStatus.loading, user: state.user));
    await _authRepository.logout();
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
    ));
  }

  void _onAuthSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) {
    emit(const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
    ));
  }
}
