class ApiConstants {
  ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1', // Android emulator localhost
  );

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 60);

  // Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  static const String startups = '/startups';
  static const String myStartup = '/startups/me';
  static const String myDashboard = '/startups/me/dashboard';
  static const String documents = '/documents';
  static const String requestUploadUrl = '/documents/request-upload-url';
  static const String investors = '/investors';
  static const String watchlist = '/investors/watchlist';
  static const String connections = '/investors/connections';

  /// Resolves a possibly-relative media path (e.g. `/media/...`) returned by
  /// the API into an absolute URL the client can load.
  static String resolveMediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final root = baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    return path.startsWith('/') ? '$root$path' : '$root/$path';
  }

  // Local storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'user_id';
  static const String userRoleKey = 'user_role';
}
