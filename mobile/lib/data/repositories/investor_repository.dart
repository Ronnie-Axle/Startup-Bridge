import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';

class InvestorRepository {
  final Dio _dio;

  InvestorRepository(ApiClient client) : _dio = client.dio;

  factory InvestorRepository.fromEnv() => InvestorRepository(ApiClient());

  Future<List<Map<String, dynamic>>> getMatches(String startupId) async {
    final response = await _dio.get(
      '${ApiConstants.investors}/matches/$startupId',
    );
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> updateMatchStatus(
    String matchId,
    String status,
  ) async {
    final response = await _dio.patch(
      '${ApiConstants.investors}/matches/$matchId/status',
      queryParameters: {'new_status': status},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
