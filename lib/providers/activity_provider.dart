import 'package:flutter/material.dart';
import 'dart:math';
import '../models/activity_model.dart';
import '../repositories/activity_repository.dart';

class ActivityProvider extends ChangeNotifier {
  final repo = ActivityRepository();
  List<ActivityModel> activities = [];
  bool isLoading = false;

  Future<void> loadActivities() async {
    isLoading = true;
    notifyListeners();

    try {
      // Try API first
      activities = await repo.fetchFromApi();
      // if any offline items exist, try to sync them
      await repo.syncOfflineToApi();
    } catch (e) {
      // fallback to offline cache
      activities = await repo.loadOffline();
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> addActivity(ActivityModel model) async {
    activities.add(model);
    notifyListeners();

    try {
      final uploaded = await repo.uploadToApi(model);
      // replace local model with server model (id may change)
      activities.removeWhere((e) => e.id == model.id);
      activities.add(uploaded);
      notifyListeners();
    } catch (e) {
      // save offline when upload fails
      await repo.saveOffline(model);
    }
  }

  Future<void> deleteActivity(String id) async {
    // Optimistically remove
    activities.removeWhere((e) => e.id == id);
    notifyListeners();

    final success = await repo.deleteFromApi(id);
    if (!success) {
      // if API delete failed, try delete in offline cache
      await repo.deleteOffline(id);
    }
  }

  // Haversine formula to calculate distance in km between two coordinates
  double _haversineDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371; // Earth radius in km
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) * cos(lat2 * pi / 180) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  Future<void> searchActivities({
    String? text,
    DateTime? from,
    DateTime? to,
    double? lat,
    double? lng,
    double? radius,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      activities = await repo.fetchFromApi(
        text: text,
        from: from,
        to: to,
        lat: lat,
        lng: lng,
        radius: radius,
      );
    } catch (e) {
      // local filter using Haversine for distance calculation
      final all = await repo.loadOffline();
      activities = all.where((a) {
        // Text search (title/id)
        if (text != null && text.isNotEmpty) {
          final q = text.toLowerCase();
          final title = (a.title ?? '').toLowerCase();
          if (!title.contains(q) && !a.id.toLowerCase().contains(q)) {
            return false;
          }
        }

        // Date range filter
        final ts = DateTime.tryParse(a.timestamp);
        if (ts != null) {
          if (from != null && ts.isBefore(from)) return false;
          if (to != null && ts.isAfter(to)) return false;
        }

        // Location radius filter
        if (lat != null && lng != null && radius != null) {
          final distance = _haversineDistance(lat, lng, a.latitude, a.longitude);
          if (distance > radius) return false;
        }

        return true;
      }).toList();
    }
    isLoading = false;
    notifyListeners();
  }
}

