import 'package:adam/core/constants/api_endpoints.dart';
import 'package:adam/data/models/activity_model.dart';
import 'package:adam/service/api_service.dart';
import 'package:adam/service/token_manager.dart';
import 'package:intl/intl.dart';

class ActivityRepository {
  final ApiService _apiService = ApiService();
  final TokenManager tokenManager = TokenManager();

  Future<void> logActivity(ActivityLogModel model) async {
    try {
      await _apiService.post(
        ApiEndpoints.logActivity,
        model.toJson(),
        headers: {
          'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
          'accept': 'application/json',
        },
      );
    } catch (e) {
      throw Exception("Failed to log activity: $e");
    }
  }

  Future<List<ActivityHistoryModel>> fetchTodayActivities(DateTime date) async {
    final formattedDate = DateFormat('yyyy-MM-dd').format(date);
    try {
      final response = await _apiService.get(
        "${ApiEndpoints.getActivities}?date=$formattedDate&limit=20&offset=0",
        headers: {
          'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
          'accept': 'application/json',
        },
      );

      final List data = response['items'] ?? [];

      return data.map((e) => ActivityHistoryModel.fromJson(e)).toList();
    } catch (e) {
      throw Exception("Failed to fetch activities: $e");
    }
  }

  Future<List<String>> fetchPhysicalActivities() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.getActivityList,
        headers: {
          'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
          'accept': 'application/json',
        },
      );

      dynamic raw = response;
      if (response is Map) {
        raw =
            response['options'] ??
            response['activities'] ??
            response['items'] ??
            response['data'] ??
            response['results'] ??
            [];
      }
      if (raw is! List) return [];

      final names = raw
          .map((e) {
            if (e is String) return e;
            if (e is Map) {
              return (e['pa_name'] ?? e['name'] ?? e['activity'] ?? e['label'])
                  ?.toString();
            }
            return null;
          })
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      return names;
    } catch (e) {
      throw Exception('Failed to fetch activities: $e');
    }
  }

  Future<void> editActivity({
    required String activityId,
    required ActivityLogModel model,
  }) async {
    try {
      await _apiService.put(
        "${ApiEndpoints.getActivities}/$activityId",
        model.toJson(),
        headers: {
          'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
          'accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );
    } catch (e) {
      throw Exception("Failed to update activity: $e");
    }
  }

  Future<void> deleteActivity(String activityId) async {
    try {
      await _apiService.delete(
        "${ApiEndpoints.getActivities}/$activityId",
        headers: {
          'Authorization': 'Bearer ${await tokenManager.getValidAccessToken()}',
          'accept': 'application/json',
        },
      );
    } catch (e) {
      throw Exception("Failed to delete activity: $e");
    }
  }
}
