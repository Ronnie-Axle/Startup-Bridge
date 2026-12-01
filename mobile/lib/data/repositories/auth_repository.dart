import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';

class AuthRepository {
  final Dio _dio;
  final TokenStore _tokenStore;

  AuthRepository(ApiClient client)
      : _dio = client.dio,
        _tokenStore = client.tokenStore;

  factory AuthRepository.fromEnv() => AuthRepository(ApiClient());

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String role = 'founder',
  }) async {
    final response = await _dio.post(
      ApiConstants.register,
      data: {
        'email': email,
        'password': password,
        'full_name': fullName,
        'phone': phone,
        'role': role,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiConstants.login,
      data: {'username': email, 'password': password},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    final tokens = Map<String, dynamic>.from(response.data as Map);
    await _tokenStore.write(
      ApiConstants.accessTokenKey,
      tokens['access_token'] as String,
    );
    await _tokenStore.write(
      ApiConstants.refreshTokenKey,
      tokens['refresh_token'] as String,
    );
    return tokens;
  }

  Future<void> logout() async {
    // Best-effort server-side revocation of outstanding refresh tokens; local
    // credentials are always cleared even if the network call fails.
    try {
      await _dio.post(ApiConstants.logout);
    } catch (_) {
      // ignored — the session is discarded locally regardless.
    }
    await _tokenStore.delete(ApiConstants.accessTokenKey);
    await _tokenStore.delete(ApiConstants.refreshTokenKey);
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get(ApiConstants.me);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> updateMe({
    String? fullName,
    String? phone,
    String? organisation,
    String? role,
  }) async {
    final response = await _dio.patch(
      ApiConstants.me,
      data: {
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (organisation != null) 'organisation': organisation,
        if (role != null) 'role': role,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
