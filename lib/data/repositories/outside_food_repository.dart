import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/data/models/outside_food_model.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';

import '../models/swap_outside_food_result_model.dart';
import '../save_week_count_outside_food.dart';

class OutsideFoodRepository {
  final ApiService _apiService = ApiService();
  final TokenManager _tokenManager = TokenManager();

  Future<List<OutsideFoodModel>> fetchOutsideFoods() async {
    try {
      print('🌐 [OutsideFoodRepository] Fetching outside foods...');

      final token = await _tokenManager.getValidAccessToken();

      if (token == null || token.isEmpty) {
        print('❌ [OutsideFoodRepository] Access token is missing');
        throw Exception('Access token missing. Please login again.');
      }

      print('📡 [GET] ${ApiEndpoints.getCuisineApi}');

      final response = await _apiService.get(
        ApiEndpoints.getCuisineApi,
        headers: {
          'Authorization': 'Bearer $token',
          'accept': 'application/json',
        },
      );

      print('📥 [OutsideFoodRepository] GET response: $response');

      final List<dynamic> items;

      if (response is List) {
        items = response;
      } else if (response is Map) {
        final data =
            response['data'] ?? response['recipes'] ?? response['items'] ?? [];

        if (data is! List) {
          throw Exception(
            'Invalid cuisine API response: expected a list of recipes.',
          );
        }

        items = data;
      } else {
        throw Exception('Unexpected cuisine API response format.');
      }

      final foods = items.map((item) {
        if (item is! Map) {
          throw Exception('Invalid recipe item: $item');
        }

        return OutsideFoodModel.fromJson(Map<String, dynamic>.from(item));
      }).toList();

      print('✅ [OutsideFoodRepository] Parsed ${foods.length} recipes');

      return foods;
    } catch (e, stackTrace) {
      print('❌ [OutsideFoodRepository] Fetch error: $e');
      print(stackTrace);
      rethrow;
    }
  }

  Future<SwapResult> addOutsideFood({
    required String date,
    required String mealSlot,
    required int quantity,
    required List<String> recipeCodes,
  }) async {
    try {
      print('🍽️ [OutsideFoodRepository] Adding selected recipe...');
      print('📅 Date: $date');
      print('🥗 Meal slot: $mealSlot');
      print('🔢 Quantity: $quantity');

      final token = await _tokenManager.getValidAccessToken();

      if (token == null || token.isEmpty) {
        print('❌ [OutsideFoodRepository] Access token is missing');
        throw Exception('Access token missing. Please login again.');
      }

      final payload = <String, dynamic>{
        'date': date,
        'meal_slot': mealSlot,
        'quantity': quantity,
        'recipe_codes': recipeCodes,
      };

      final endpoint = ApiEndpoints.swapOutsideFood;

      print('📡 [POST] $endpoint');
      print('📦 [POST] Request payload: $payload');

      final response = await _apiService.post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $token',
          'accept': 'application/json',
          'Content-Type': 'application/json',
        },
        payload,
      );

      print('✅ [OutsideFoodRepository] Recipe added successfully');
      print('📥 [OutsideFoodRepository] POST response: $response');
      await SwapCountStore.save(response['week_count']);

      return SwapResult.fromJson(Map<String, dynamic>.from(response));
    } catch (e, stackTrace) {
      print('❌ [OutsideFoodRepository] Add recipe error: $e');
      print(stackTrace);
      rethrow;
    }
  }
}
