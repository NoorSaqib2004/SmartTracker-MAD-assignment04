import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/activity_model.dart';

class ApiService {
  // Default to emulator mapping; replace with server IP when testing on device
  static const baseUrl = String.fromEnvironment('API_BASE', defaultValue: 'http://10.0.2.2:3000');

  static Future<List<ActivityModel>> fetchActivities({
    String? text,
    DateTime? from,
    DateTime? to,
    double? lat,
    double? lng,
    double? radius,
  }) async {
    final params = <String, String>{};
    if (text != null && text.isNotEmpty) params['q'] = text;
    if (from != null) params['from'] = from.toIso8601String();
    if (to != null) params['to'] = to.toIso8601String();
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    if (radius != null) params['radius'] = radius.toString();

    final uri = Uri.parse('$baseUrl/activities').replace(queryParameters: params.isNotEmpty ? params : null);
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List;
      return data.map((e) => ActivityModel.fromJson(e)).toList();
    } else {
      throw Exception('Failed to load activities');
    }
  }

  static Future<ActivityModel> uploadActivity(ActivityModel model) async {
    final uri = Uri.parse('$baseUrl/activities');
    final body = Map<String, dynamic>.from(model.toJson());

    // If we have a local imagePath and imageBase64 not provided, encode it
    if ((body['imageBase64'] == null || (body['imageBase64'] as String).isEmpty) && model.imagePath != null) {
      try {
        final file = File(model.imagePath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          body['imageBase64'] = base64Encode(bytes);
        }
      } catch (_) {
        // ignore
      }
    }

    final response = await http.post(uri,
        headers: {"Content-Type": "application/json"}, body: jsonEncode(body)).timeout(const Duration(seconds: 20));

    if (response.statusCode == 201 || response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return ActivityModel.fromJson(data);
    } else {
      throw Exception('Failed to upload activity');
    }
  }

  static Future<bool> deleteActivity(String id) async {
    final uri = Uri.parse('$baseUrl/activities/$id');
    final response = await http.delete(uri).timeout(const Duration(seconds: 10));
    return response.statusCode == 200;
  }
}

