import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';
import 'package:startup_bridge/data/repositories/auth_repository.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';
import 'package:startup_bridge/data/repositories/investor_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

class _MemoryTokenStore implements TokenStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class _RecordedRequest {
  final String method;
  final String path;
  final String? contentType;
  final String? query;
  final Map<String, dynamic> headers;
  final Object? data;

  const _RecordedRequest({
    required this.method,
    required this.path,
    required this.contentType,
    required this.query,
    required this.headers,
    required this.data,
  });
}

class _TestAdapter implements HttpClientAdapter {
  ResponseBody Function(RequestOptions options) respond;
  final List<_RecordedRequest> requests = [];

  _TestAdapter(this.respond);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(
      _RecordedRequest(
        method: options.method,
        path: options.uri.path,
        contentType: options.contentType,
        query: options.uri.query,
        headers: Map<String, dynamic>.from(options.headers),
        data: options.data,
      ),
    );
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

void main() {
  late _MemoryTokenStore tokenStore;
  late _TestAdapter adapter;
  late ApiClient client;

  setUp(() {
    tokenStore = _MemoryTokenStore();
    adapter = _TestAdapter((_) => _jsonResponse({}));
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://localhost:8000/api/v1',
        headers: {'Content-Type': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    client = ApiClient(dio: dio, tokenStore: tokenStore);
  });

  test('login sends the backend OAuth form and stores both tokens', () async {
    adapter.respond = (_) => _jsonResponse({
          'access_token': 'access-1',
          'refresh_token': 'refresh-1',
          'token_type': 'bearer',
        });

    await AuthRepository(client).login(
      email: 'founder@example.com',
      password: 'strong-password',
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/auth/login');
    expect(request.contentType, Headers.formUrlEncodedContentType);
    expect(tokenStore.values[ApiConstants.accessTokenKey], 'access-1');
    expect(tokenStore.values[ApiConstants.refreshTokenKey], 'refresh-1');
  });

  test('account registration sends fields accepted by the backend model',
      () async {
    adapter.respond = (_) => _jsonResponse({
          'id': 'user-1',
          'email': 'founder@example.com',
          'role': 'founder',
        });

    await AuthRepository(client).register(
      email: 'founder@example.com',
      password: 'strong-password',
      fullName: 'Startup Founder',
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/auth/register');
    expect(request.data, containsPair('full_name', 'Startup Founder'));
    expect(request.data, containsPair('role', 'founder'));
  });

  test('startup registration sends fields accepted by the backend schema',
      () async {
    adapter.respond = (_) => _jsonResponse({'id': 'startup-1'});

    await StartupRepository(client).createStartup(
      name: 'Northstar',
      sector: 'Fintech',
      stage: 'early',
      description: 'Mobile money tools',
    );

    final request = adapter.requests.single;
    expect(request.path, '/api/v1/startups/');
    expect(request.method, 'POST');
    expect(request.data, containsPair('stage', 'early'));
    expect(request.data, containsPair('description', 'Mobile money tools'));
  });

  test('document list and investor match calls use backend resource paths',
      () async {
    adapter.respond = (options) => _jsonResponse(
          options.uri.path == '/api/v1/documents/'
              ? [
                  {
                    'id': 'document-1',
                    'file_name': 'plan.pdf',
                  }
                ]
              : [
                  {
                    'id': 'match-1',
                    'investor_id': 'investor-1',
                    'match_score': 0.9,
                  }
                ],
        );

    final documents =
        await DocumentRepository(client).listDocuments('startup-1');
    final matches = await InvestorRepository(client).getMatches('startup-1');

    expect(documents.single['file_name'], 'plan.pdf');
    expect(adapter.requests[0].path, '/api/v1/documents/');
    expect(adapter.requests[0].query, 'startup_id=startup-1');
    expect(matches.single['match_score'], 0.9);
    expect(adapter.requests[1].path, '/api/v1/investors/matches/startup-1');
  });

  test('401 refresh sends the token in the request body and retries once',
      () async {
    tokenStore.values[ApiConstants.accessTokenKey] = 'expired';
    tokenStore.values[ApiConstants.refreshTokenKey] = 'refresh-1';
    var protectedRequests = 0;
    adapter.respond = (options) {
      if (options.uri.path == '/api/v1/auth/refresh') {
        return _jsonResponse({
          'access_token': 'access-2',
          'refresh_token': 'refresh-2',
          'token_type': 'bearer',
        });
      }
      protectedRequests++;
      if (protectedRequests == 1) {
        return _jsonResponse({'detail': 'expired'}, statusCode: 401);
      }
      return _jsonResponse({'status': 'ok'});
    };

    final response = await client.dio.get('/health');

    expect(response.data['status'], 'ok');
    expect(adapter.requests[1].path, '/api/v1/auth/refresh');
    expect(adapter.requests[1].data, containsPair('refresh_token', 'refresh-1'));
    expect(adapter.requests.last.headers['Authorization'], 'Bearer access-2');
    expect(tokenStore.values[ApiConstants.accessTokenKey], 'access-2');
  });
}
