//
// import 'package:adam/core/constants/api_endpoints.dart';
// import 'package:adam/service/api_service.dart';
//
// class AuthRepository {
//   final ApiService _apiService = ApiService();
//
//   Future<Map<String, dynamic>> login(String participantId, String password) async {
//     final Map<String, dynamic> body = {
//       'email': participantId,
//       'password': password,
//     };
//     final response = await _apiService.post(ApiEndpoints.login, body);
//
//     // Assumes response contains user data or a token. Adjust accordingly.
//     return response as Map<String, dynamic>;
//   }
// }


import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

class AuthRepository {
  final ApiService _apiService = ApiService();
  final TokenManager _tokenManager = TokenManager();

  Future<Map<String, dynamic>> login(
      String participantId,
      String password,
      ) async {
    try {
      print('🔐 [AuthRepository] Login started.');
      print('👤 Participant ID: $participantId');

      final body = <String, dynamic>{
        'email': participantId,
        'password': password,
      };

      final response = await _apiService.post(
        ApiEndpoints.login,
        body,
      );

      if (response is! Map) {
        throw Exception('Invalid login response format.');
      }

      final result = Map<String, dynamic>.from(response);
      final nested = result['data'];

      final tokenData = nested is Map
          ? Map<String, dynamic>.from(nested)
          : result;

      final accessToken =
          tokenData['access_token'] ?? tokenData['accessToken'];

      final refreshToken =
          tokenData['refresh_token'] ?? tokenData['refreshToken'];

      if (accessToken is! String || accessToken.isEmpty) {
        throw Exception('Access token missing in login response.');
      }

      await _tokenManager.saveTokens(
        accessToken: accessToken,
        refreshToken:
        refreshToken is String ? refreshToken : null,
      );

      print('✅ [AuthRepository] Login tokens saved.');

      return result;
    } catch (e, stackTrace) {
      print('❌ [AuthRepository] Login failed: $e');
      print(stackTrace);
      rethrow;
    }
  }
}

