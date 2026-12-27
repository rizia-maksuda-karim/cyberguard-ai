import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/token_storage.dart';
import '../data/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository, this._tokenStorage)
      : super(const AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginSubmitted>(_onLoginSubmitted);
    on<LogoutRequested>(_onLogoutRequested);
  }

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AuthState> emit,
  ) async {
    final accessToken = await _tokenStorage.readAccessToken();
    final role = await _tokenStorage.readRole();
    if (accessToken != null && accessToken.isNotEmpty && role != null) {
      emit(Authenticated(role));
    } else {
      emit(const Unauthenticated());
    }
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final role = await _repository.login(event.email, event.password);
      emit(Authenticated(role));
    } on DioException catch (error) {
      emit(AuthFailure(_messageFor(error)));
    } on FormatException {
      emit(const AuthFailure('Cannot reach server. Check your connection.'));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    emit(const Unauthenticated());
  }

  String _messageFor(DioException error) {
    switch (error.response?.statusCode) {
      case 401:
        return 'Invalid email or password';
      case 429:
        return 'Too many attempts. Try again in a few minutes.';
      case 403:
        return 'Account is disabled';
      default:
        return 'Cannot reach server. Check your connection.';
    }
  }
}
