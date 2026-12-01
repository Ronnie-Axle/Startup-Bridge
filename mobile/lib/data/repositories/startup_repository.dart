import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';

import 'dart:typed_data';

class StartupRepository {
  final Dio _dio;

  StartupRepository(ApiClient client) : _dio = client.dio;

  factory StartupRepository.fromEnv() => StartupRepository(ApiClient());

  /// Route sentinel used when no startup id was supplied by the caller.
  static const String demoStartupId = 'demo-startup';

  /// Resolves the founder's own startup id. Returns [given] unchanged when it is
  /// a concrete id; otherwise falls back to the caller's own startup
  /// (`GET /startups/me`) — this is how the bottom-nav tabs, which carry no id,
  /// find the right startup.
  static Future<String> resolveCurrentId(String? given) async {
    if (given != null && given.isNotEmpty && given != demoStartupId) {
      return given;
    }
    final startup = await StartupRepository.fromEnv().getMyStartup();
    return startup['id'].toString();
  }

  Future<Map<String, dynamic>> createStartup({
    required String name,
    required String sector,
    required String stage,
    String? description,
    String? website,
    String district = 'Kampala',
    String? registrationNumber,
  }) async {
    final response = await _dio.post(
      '${ApiConstants.startups}/',
      data: {
        'name': name,
        'sector': sector,
        'stage': stage,
        'description': description,
        'website': website,
        'district': district,
        'registration_number': registrationNumber,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// The calling founder's primary startup (`GET /startups/me`).
  Future<Map<String, dynamic>> getMyStartup() async {
    final response = await _dio.get(ApiConstants.myStartup);
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Aggregated founder dashboard (`GET /startups/me/dashboard`).
  Future<Map<String, dynamic>> getMyDashboard() async {
    final response = await _dio.get(ApiConstants.myDashboard);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> updateStartup(
    String startupId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _dio.patch(
      '${ApiConstants.startups}/$startupId',
      data: payload,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Upload a startup logo / profile photo (`POST /startups/{id}/logo`).
  Future<Map<String, dynamic>> uploadLogo({
    required String startupId,
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType.parse(mimeType),
      ),
    });
    final response = await _dio.post(
      '${ApiConstants.startups}/$startupId/logo',
      data: form,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getChecks(String startupId) async {
    final response = await _dio.get('${ApiConstants.startups}/$startupId/checks');
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getConnectionRequests(
      String startupId) async {
    final response = await _dio.get(
      '${ApiConstants.startups}/$startupId/connection-requests',
    );
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> listStartups({
    String? sector,
    String? stage,
  }) async {
    final response = await _dio.get(
      '${ApiConstants.startups}/',
      queryParameters: {
        if (sector != null) 'sector': sector,
        if (stage != null) 'stage': stage,
      },
    );
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getStartup(String startupId) async {
    final response = await _dio.get('${ApiConstants.startups}/$startupId');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> getComplianceStatus(String startupId) async {
    final response = await _dio.get(
      '${ApiConstants.startups}/$startupId/compliance',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> analyzeStartup(String startupId) async {
    final response = await _dio.post(
      '${ApiConstants.startups}/$startupId/analyze',
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
