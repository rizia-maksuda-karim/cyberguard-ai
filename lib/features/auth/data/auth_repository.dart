import 'package:dio/dio.dart';

import '../../../core/token_storage.dart';

class AuthRepository {
  AuthRepository(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<String> login(String email, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final data = response.data;
    if (data == null ||
        data['access_token'] is! String ||
        data['refresh_token'] is! String ||
        data['role'] is! String) {
      throw const FormatException('Invalid login response');
    }

    final role = data['role'] as String;
    await _tokenStorage.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
      role: role,
    );
    return role;
  }

  Future<void> logout() => _tokenStorage.clear();
}
