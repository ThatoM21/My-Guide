import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_session.dart';

class TripsApi {
  static Future<List<Map<String, dynamic>>> _list(String path) async {
    final response = await AuthSession.send(
      (headers) => http.get(ApiConfig.auth(path), headers: headers),
    );
    throwIfFailed(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await AuthSession.send((headers) {
      final uri = ApiConfig.auth(path);
      final encoded = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'POST':
          return http.post(uri, headers: headers, body: encoded);
        case 'PATCH':
          return http.patch(uri, headers: headers, body: encoded);
        case 'DELETE':
          return http.delete(uri, headers: headers);
        default:
          return http.get(uri, headers: headers);
      }
    });
    throwIfFailed(response);
    if (response.body.isEmpty) return {};
    return decodeJsonMap(response.body);
  }

  static Future<List<Map<String, dynamic>>> favorites() =>
      _list('/api/trips/favorites/');

  static Future<void> addFavorite(String placeId) async {
    await _send('POST', '/api/trips/favorites/', body: {'place': placeId});
  }

  static Future<void> removeFavorite(String placeId) async {
    await _send('DELETE', '/api/trips/favorites/$placeId/');
  }

  static Future<List<Map<String, dynamic>>> bucketList() =>
      _list('/api/trips/bucket-list/');

  static Future<void> addBucketItem(String placeId) async {
    await _send('POST', '/api/trips/bucket-list/', body: {'place': placeId});
  }

  static Future<void> setBucketCompleted(String id, bool completed) async {
    await _send(
      'PATCH',
      '/api/trips/bucket-list/$id/',
      body: {'is_completed': completed},
    );
  }

  static Future<void> removeBucketItem(String id) async {
    await _send('DELETE', '/api/trips/bucket-list/$id/');
  }

  static Future<List<Map<String, dynamic>>> visited() =>
      _list('/api/trips/visited/');

  static Future<void> markVisited(String placeId) async {
    await _send('POST', '/api/trips/visited/', body: {'place': placeId});
  }

  static Future<void> removeVisited(String id) async {
    await _send('DELETE', '/api/trips/visited/$id/');
  }

  static Future<List<Map<String, dynamic>>> itineraries() =>
      _list('/api/trips/itineraries/');

  static Future<Map<String, dynamic>> createItinerary(String title) =>
      _send('POST', '/api/trips/itineraries/', body: {'title': title});

  static Future<Map<String, dynamic>> createDay(
    String itineraryId,
    Map<String, dynamic> body,
  ) =>
      _send('POST', '/api/trips/itineraries/$itineraryId/days/', body: body);

  static Future<void> updateDay(
    String itineraryId,
    String dayId,
    Map<String, dynamic> body,
  ) async {
    await _send(
      'PATCH',
      '/api/trips/itineraries/$itineraryId/days/$dayId/',
      body: body,
    );
  }

  static Future<void> deleteDay(String itineraryId, String dayId) async {
    await _send('DELETE', '/api/trips/itineraries/$itineraryId/days/$dayId/');
  }

  static Future<void> createItem(
    String itineraryId,
    String dayId,
    Map<String, dynamic> body,
  ) async {
    await _send(
      'POST',
      '/api/trips/itineraries/$itineraryId/days/$dayId/items/',
      body: body,
    );
  }

  static Future<void> deleteItem(
    String itineraryId,
    String dayId,
    String itemId,
  ) async {
    await _send(
      'DELETE',
      '/api/trips/itineraries/$itineraryId/days/$dayId/items/$itemId/',
    );
  }
}
