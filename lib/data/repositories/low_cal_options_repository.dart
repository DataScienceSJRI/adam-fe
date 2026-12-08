import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

class LowCalRepository {
  final ApiService _apiService = ApiService();
  final TokenManager _tokenManager = TokenManager();

  Future<Map<String, String>> _headers() async => {
    'accept': 'application/json',
    'Authorization': 'Bearer ${await _tokenManager.getValidAccessToken()}',
  };

  Future<List<Map<String, dynamic>>> fetchOptions() async {
    final response = await _apiService.get(
      ApiEndpoints.lowCalOptions,
      headers: await _headers(),
    );

    dynamic raw = response;
    if (response is Map) {
      raw =
          response['items'] ??
          response['data'] ??
          response['results'] ??
          response['options'] ??
          [];
    }
    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> fetchDetails(String recipeCode) async {
    final response = await _apiService.get(
      '${ApiEndpoints.lowCalOptions}/$recipeCode',
      headers: await _headers(),
    );
    if (response is! Map) return {};
    return Map<String, dynamic>.from(response);
  }
}
