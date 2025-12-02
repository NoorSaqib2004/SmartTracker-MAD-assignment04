import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_model.dart';
import '../services/api_service.dart';

class ActivityRepository {
  static const _offlineKey = 'offline';

  Future<List<ActivityModel>> fetchFromApi({
    String? text,
    DateTime? from,
    DateTime? to,
    double? lat,
    double? lng,
    double? radius,
  }) async {
    return await ApiService.fetchActivities(
      text: text,
      from: from,
      to: to,
      lat: lat,
      lng: lng,
      radius: radius,
    );
  }

  Future<ActivityModel> uploadToApi(ActivityModel model) async {
    return await ApiService.uploadActivity(model);
  }

  Future<bool> deleteFromApi(String id) async {
    try {
      return await ApiService.deleteActivity(id);
    } catch (e) {
      return false;
    }
  }

  Future<void> saveOffline(ActivityModel model) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> cache = prefs.getStringList(_offlineKey) ?? [];

    // keep only last 5
    if (cache.length >= 5) cache.removeAt(0);

    cache.add(jsonEncode(model.toJson()));
    await prefs.setStringList(_offlineKey, cache);
  }

  Future<List<ActivityModel>> loadOffline() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> cache = prefs.getStringList(_offlineKey) ?? [];
    return cache.map((e) => ActivityModel.fromJson(jsonDecode(e))).toList();
  }

  Future<void> deleteOffline(String id) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> cache = prefs.getStringList(_offlineKey) ?? [];
    cache.removeWhere((e) {
      final model = ActivityModel.fromJson(jsonDecode(e));
      return model.id == id;
    });
    await prefs.setStringList(_offlineKey, cache);
  }

  Future<void> syncOfflineToApi() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> cache = prefs.getStringList(_offlineKey) ?? [];
    if (cache.isEmpty) return;

    List<String> remaining = [];
    for (var item in cache) {
      try {
        final model = ActivityModel.fromJson(jsonDecode(item));
        await uploadToApi(model);
      } catch (e) {
        remaining.add(item);
      }
    }

    await prefs.setStringList(_offlineKey, remaining);
  }
}
