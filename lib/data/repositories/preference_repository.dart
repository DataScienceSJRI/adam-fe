import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

class PreferenceRepository {
  final ApiService _apiService = ApiService();
  final TokenManager tokenManager = TokenManager();

  Future<Map<String, String>> _headers() async {
    final token = await tokenManager.getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw Exception("Access token missing");
    }
    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  List<dynamic> _asList(dynamic response) {
    if (response is List) return response;
    if (response is Map) {
      final inner =
          response['data'] ?? response['items'] ?? response['options'];
      if (inner is List) return inner;
    }
    return [];
  }

  Future<List<dynamic>> getOptions(String category) async {
    print("Category is $category");
    final response = await _apiService.get(
      '${ApiEndpoints.preferenceOptions}?category=$category',
      headers: await _headers(),
    );
    return _asList(response);
  }

  Future<List<dynamic>> getSelected() async {
    final response = await _apiService.get(
      ApiEndpoints.preferences,
      headers: await _headers(),
    );
    return _asList(response);
  }

  Future<void> addPreferencesBulk({
    required String mealTime,
    required List<String> subCategories,
    String reaction = 'liked',
  }) async {
    final headers = await _headers();
    headers['Content-Type'] = 'application/json';

    final response = await _apiService.post(
      ApiEndpoints.preferencesBulk,
      {
        "meal_time": mealTime,
        "reaction": reaction,
        "sub_categories": subCategories,
      },
      headers: headers,
    );
    print("✅ BULK PREFERENCES SAVED ===== $response");
  }Future<Map<String, dynamic>> getProfile() async {
    final response = await _apiService.get(
      ApiEndpoints.getProfile, // use your existing GET profile endpoint
      headers: await _headers(),
    );
    if (response is Map) return Map<String, dynamic>.from(response);
    return {};
  }
}
