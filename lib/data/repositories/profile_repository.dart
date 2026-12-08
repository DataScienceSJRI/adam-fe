import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/data/models/profile_model.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileRepository {
  final ApiService _api;

  ProfileRepository({ApiService? api}) : _api = api ?? ApiService();

  Future<ProfileModel> fetchProfile() async {

    final TokenManager tokenManager = TokenManager();
    final response = await _api.get(
      ApiEndpoints.getProfile,
      headers: {
        'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
        'accept': 'application/json',
      },
    );

    return ProfileModel.fromJson(response);
  }

  Future<bool> updateProfile(ProfileModel profile) async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString('access_token');
    final body = {
      "user_id": profile.userId,
      "age": profile.age,
      "gender": profile.gender,
      "weight": profile.weight,
      "height": profile.height,
      "hba1c": profile.hba1c,
      "activity_level": profile.activityLevel,
      "diet_restrictions": profile.dietRestrictions,
      "breakfast_time": profile.breakfastTime,
      "lunch_time": profile.lunchTime,
      "dinner_time": profile.dinnerTime,
    };

    final response = await _api.put(
      ApiEndpoints.getProfile,
      body,
      headers: {'Authorization': 'Bearer $token', 'accept': 'application/json'},
    );
    print("✅ PUT Profile ===== $response");

    return true;
  }
  Future<Map<String, dynamic>> fetchProfileRaw() async {
    final token = await TokenManager().getValidAccessToken();
    final response = await _api.get(
      ApiEndpoints.getProfile,
      headers: {'Authorization': 'Bearer $token', 'accept': 'application/json'},
    );
    return response is Map ? Map<String, dynamic>.from(response) : {};
  }

  /// Changes only the diet fields and sends the full profile back,
  /// so nothing else is overwritten by a partial PUT.
  Future<bool> updateDietPreferences({
    required String? dietaryType,
    required List<String> nonVegDays,
    required List<String> nonVegTypes,
    required bool milletsPreferred,
  }) async {
    final token = await TokenManager().getValidAccessToken();
    final body = await fetchProfileRaw();

    body['dietary_type'] = dietaryType;
    body['non_veg_days'] = nonVegDays;
    body['non_veg_types'] = nonVegTypes;
    body['millets_preferred'] = milletsPreferred;

    // Read-only on the client; remove if the backend rejects them in PUT.
    body.remove('profile_url');

    final response = await _api.put(
      ApiEndpoints.getProfile,
      body,
      headers: {
        'Authorization': 'Bearer $token',
        'accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );
    print("✅ PUT diet preferences ===== $response");
    return true;
  }
}
