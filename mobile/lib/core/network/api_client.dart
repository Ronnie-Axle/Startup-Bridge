import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';

abstract interface class TokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureTokenStore implements TokenStore {
  final FlutterSecureStorage _storage;

  const SecureTokenStore(
      [FlutterSecureStorage storage = const FlutterSecureStorage()])
      : _storage = storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class ApiClient {
  final Dio dio;
  final TokenStore tokenStore;

  ApiClient({Dio? dio, TokenStore? tokenStore})
      : dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConstants.baseUrl,
                connectTimeout: ApiConstants.connectTimeout,
                receiveTimeout: ApiConstants.receiveTimeout,
                headers: {'Content-Type': 'application/json'},
              ),
            ),
        tokenStore = tokenStore ?? const SecureTokenStore() {
    this.dio.interceptors.addAll([
      _AuthInterceptor(this.tokenStore, this.dio),
    ]);
  }
}

class _AuthInterceptor extends Interceptor {
  final TokenStore _storage;
  final Dio _dio;

  _AuthInterceptor(this._storage, this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.read(ApiConstants.accessTokenKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 &&
        err.requestOptions.extra['skipAuthRefresh'] != true &&
        err.requestOptions.extra['authRetried'] != true) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        final token = await _storage.read(ApiConstants.accessTokenKey);
        err.requestOptions.headers['Authorization'] = 'Bearer $token';
        err.requestOptions.extra['authRetried'] = true;
        final retry = await _dio.fetch(err.requestOptions);
        return handler.resolve(retry);
      }
    }
    handler.next(err);
  }

  Future<bool> _tryRefresh() async {
    try {
      final refreshToken = await _storage.read(ApiConstants.refreshTokenKey);
      if (refreshToken == null) return false;

      final response = await _dio.post(
        ApiConstants.refresh,
        queryParameters: {'refresh_token': refreshToken},
        options: Options(extra: {'skipAuthRefresh': true}),
      );
      await _storage.write(
        ApiConstants.accessTokenKey,
        response.data['access_token'] as String,
      );
      await _storage.write(
        ApiConstants.refreshTokenKey,
        response.data['refresh_token'] as String,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
