// Login and registration against the FastAPI backend.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/backend.dart';

class AuthState extends Equatable {
  final bool isAuthenticated;
  final String name;
  final String email;

  const AuthState({
    this.isAuthenticated = false,
    this.name = '',
    this.email = '',
  });

  @override
  List<Object?> get props => [isAuthenticated, name, email];
}

/// Form validators (only the minimum checks the demo needs).
class AuthValidators {
  AuthValidators._();

  static String? name(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Full name is required' : null;

  static String? email(String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Email is required';
    if (!value.contains('@')) return 'Enter a valid email';
    return null;
  }

  static String? password(String? v) =>
      (v == null || v.isEmpty) ? 'Password is required' : null;

  static String? Function(String?) confirm(String Function() original) {
    return (v) {
      if (v == null || v.isEmpty) return 'Confirm your password';
      if (v != original()) return 'Passwords do not match';
      return null;
    };
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthState());

  static const _kToken = 'auth_token';

  final FlutterSecureStorage _storage = FlutterSecureStorage();

  /// Used by the splash screen. Returns true if a saved login still works.
  Future<bool> restoreSession() async {
    try {
      final token = await _storage.read(key: _kToken);
      if (token == null) return false;
      await _signIn(token);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    final token = await Backend.instance.login(email, password);
    if (remember) await _storage.write(key: _kToken, value: token);
    await _signIn(token);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required bool remember,
  }) async {
    await Backend.instance.register(name, email, password);
    await login(email: email, password: password, remember: remember);
  }

  Future<void> logout() async {
    try {
      await _storage.deleteAll();
    } catch (_) {}
    Backend.instance.stop();
    emit(const AuthState());
  }

  Future<void> _signIn(String token) async {
    final me = await Backend.instance.start(token);
    emit(AuthState(
      isAuthenticated: true,
      name: me['username'] as String,
      email: me['email'] as String,
    ));
  }
}
