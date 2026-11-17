import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_session.dart';

const categoryLabels = {
  'attraction': 'Attraction',
  'hotel': 'Hotel',
  'restaurant': 'Restaurant',
  'shopping': 'Shopping',
  'event': 'Event',
};

class PlacesRepository {
  PlacesRepository._();
  static final instance = PlacesRepository._();

  List<Map<String, dynamic>>? _cache;

  Future<List<Map<String, dynamic>>> load({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache!;
    final response = await http
        .get(ApiConfig.auth('/api/tourism/places/'))
        .timeout(const Duration(seconds: 20));
    throwIfFailed(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw ApiException('Place catalogue was not a list.');
    }
    _cache = decoded
        .whereType<Map>()
        .map((item) => catalogPlace(Map<String, dynamic>.from(item)))
        .toList();
    return _cache!;
  }

  Future<List<Map<String, dynamic>>> byCategory(String label) async {
    final places = await load();
    return places.where((place) => place['category'] == label).toList();
  }
}

Map<String, dynamic> catalogPlace(Map<String, dynamic> json) {
  final slug = json['category']?.toString() ?? '';
  final rating = json['rating'];
  return {
    'id': json['id']?.toString() ?? '',
    'title': json['title']?.toString() ?? '',
    'location': json['location']?.toString() ?? '',
    'lat': (json['lat'] as num?)?.toDouble() ?? 0,
    'lng': (json['lng'] as num?)?.toDouble() ?? 0,
    'rating': rating == null ? '0' : rating.toString(),
    'category': categoryLabels[slug] ?? _titleCase(slug),
    'categorySlug': slug,
    'image': json['image']?.toString() ?? '',
    'description': json['description']?.toString() ?? '',
    'moreInfo': json['moreInfo']?.toString() ?? '',
    'hours': json['hours']?.toString() ?? '',
    'distance': json['distance']?.toString() ?? '',
    'website': json['website_url']?.toString() ?? '',
    'cuisine': json['cuisine']?.toString() ?? '',
  };
}

String _titleCase(String slug) {
  if (slug.isEmpty) return 'Place';
  return slug[0].toUpperCase() + slug.substring(1);
}
