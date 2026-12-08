import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

class LogoutRepository {
  final ApiService _apiService = ApiService();
  final TokenManager _tokenManager = TokenManager();

  Future<bool> logout() async {
    try {
      print('🚪 [LogoutRepository] Starting logout...');

      final token = await _tokenManager.getValidAccessToken();

      if (token == null || token.isEmpty) {
        print(
          '⚠️ [LogoutRepository] Access token is missing. '
          'Cannot call logout API.',
        );
        return false;
      }

      final endpoint = ApiEndpoints.logout;

      print('📡 [POST] $endpoint');

      final response = await _apiService.post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $token',
          'accept': 'application/json',
          'Content-Type': 'application/json',
        },
        <String, dynamic>{},
      );

      print('📥 [LogoutRepository] Logout response: $response');

      if (response is Map) {
        final statusCode =
            response['status_code'] ??
            response['statusCode'] ??
            response['status'];

        if (statusCode is int) {
          final success =
              statusCode == 200 || statusCode == 201 || statusCode == 204;

          print(
            success
                ? '✅ [LogoutRepository] Logout successful'
                : '❌ [LogoutRepository] Logout failed: $statusCode',
          );

          return success;
        }
      }

      print('✅ [LogoutRepository] Logout request completed');
      return true;
    } catch (e, stackTrace) {
      print('❌ [LogoutRepository] Logout error: $e');
      print(stackTrace);
      return false;
    }
  }
}
