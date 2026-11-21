import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider)),
);

/// Chamadas HTTP de autenticação (rotas /api/v1/auth/** e /users/me).
///
/// Os repositórios só falam com a API e convertem JSON ↔ modelos.
/// Não guardam estado: isso é trabalho dos controllers (Riverpod).
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required String nativeLanguage,
  }) =>
      _session('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
        'nativeLanguage': nativeLanguage,
      });

  Future<AuthSession> login(String email, String password) =>
      _session('/auth/login', {'email': email, 'password': password});

  Future<AuthSession> loginWithGoogle(String idToken, {String? nativeLanguage}) =>
      _session('/auth/google', {'idToken': idToken, 'nativeLanguage': nativeLanguage});

  Future<AuthSession> loginWithApple(String identityToken, {String? name, String? nativeLanguage}) =>
      _session('/auth/apple', {
        'idToken': identityToken,
        'name': name,
        'nativeLanguage': nativeLanguage,
      });

  Future<void> logout(String refreshToken) async {
    try {
      await _dio.post<void>('/auth/logout', data: {'refreshToken': refreshToken});
    } catch (_) {
      // Logout local acontece sempre, mesmo que o servidor não responda.
    }
  }

  Future<UserProfile> me() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      return UserProfile.fromJson(response.data!);
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<AuthSession> _session(String path, Map<String, dynamic> body) async {
    try {
      body.removeWhere((key, value) => value == null);
      final response = await _dio.post<Map<String, dynamic>>(path, data: body);
      return AuthSession.fromJson(response.data!);
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
