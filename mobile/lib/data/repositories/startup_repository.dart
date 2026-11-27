import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';

class StartupRepository {
  final Dio _dio;

  StartupRepository(ApiClient client) : _dio = client.dio;

  factory StartupRepository.fromEnv() => StartupRepository(ApiClient());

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
