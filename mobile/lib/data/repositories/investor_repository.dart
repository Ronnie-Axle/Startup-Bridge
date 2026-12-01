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
      '${ApiConstants.investors}/matches/$matchId',
      data: {'status': status},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  // ── Watchlist ────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getWatchlist() async {
    final response = await _dio.get(ApiConstants.watchlist);
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> addToWatchlist(String startupId) async {
    await _dio.post('${ApiConstants.watchlist}/$startupId');
  }

  Future<void> removeFromWatchlist(String startupId) async {
    await _dio.delete('${ApiConstants.watchlist}/$startupId');
  }

  // ── Connection requests ──────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getConnections() async {
    final response = await _dio.get(ApiConstants.connections);
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createConnection({
    required String startupId,
    String interestType = 'invest',
    String? message,
  }) async {
    final response = await _dio.post(
      ApiConstants.connections,
      data: {
        'startup_id': startupId,
        'interest_type': interestType,
        'message': message,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
