import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'api_config.dart';

class RecognitionException implements Exception {
  RecognitionException(this.message);
  final String message;

  @override
  String toString() => message;
}

class RecognitionApi {
  Future<Map<String, dynamic>> recognize(XFile image) async {
  final request = http.MultipartRequest(
    'POST',
    ApiConfig.recognition('/api/recognition/recognize/'),
  );

  if (kIsWeb) {
    final bytes = await image.readAsBytes();

    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: image.name,
      ),
    );
  } else {
    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        image.path,
      ),
    );
  }

  final streamed = await request.send().timeout(
    const Duration(seconds: 60),
  );

  final body = await streamed.stream.bytesToString();
  final data = _decode(body);

  if (streamed.statusCode >= 400 || data['success'] == false) {
    throw RecognitionException(
      _errorText(data) ??
      'Recognition failed (${streamed.statusCode}).',
    );
  }

  return Map<String, dynamic>.from(
    data['result'] as Map? ?? data,
  );
}

  Future<Map<String, dynamic>> guide(Map<String, dynamic> recognition) async {
    final response = await http
        .post(
          ApiConfig.recognition('/api/recognition/guide/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(recognition),
        )
        .timeout(const Duration(seconds: 90));
    final data = _decode(response.body);
    if (response.statusCode >= 400 || data['success'] == false) {
      throw RecognitionException(
        _errorText(data) ?? 'Guide failed (${response.statusCode}).',
      );
    }
    return data;
  }

  static const sectionTitles = {
    'summary': 'Overview',
    'why_visit': 'Why Visit',
    'history': 'The Story',
    'what_to_see': 'Highlights',
    'best_time_to_visit': 'When to Go',
    'how_long_to_stay': 'Time Needed',
    'getting_there': 'Getting There',
    'tickets_and_entry': 'Visitor Info',
    'accessibility': 'Accessibility',
    'what_to_bring': 'What to Bring',
    'food_and_drink': 'Local Flavours',
    'nearby': 'Explore Nearby',
    'etiquette': 'Good to Know',
    'photo_spots': 'Best Views',
    'with_children': 'For Families',
    'safety': 'Travel Tips',
    'suggested_visit': 'Your Journey',
  };

  String guideText(Map<String, dynamic> data) {
    final guide = data['guide'];
    if (guide is! Map) return '';
    final parts = <String>[];
    for (final entry in sectionTitles.entries) {
      final value = guide[entry.key];
      if (value is String && value.trim().isNotEmpty) {
        parts.add('${entry.value}\n${value.trim()}');
      } else if (value is List && value.isNotEmpty) {
        final lines = value
            .map((item) => item.toString().trim())
            .where((item) => item.isNotEmpty);
        if (lines.isNotEmpty) {
          parts.add('${entry.value}\n${lines.join('\n')}');
        }
      }
    }
    return parts.join('\n\n');
  }

  Future<Map<String, dynamic>> chat({
    required Map<String, dynamic> place,
    String message = '',
    List<Map<String, String>> history = const [],
    bool intro = false,
  }) async {
    final response = await http
        .post(
          ApiConfig.recognition('/api/recognition/chat/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'place': place,
            'message': message,
            'history': history,
            'intro': intro,
          }),
        )
        .timeout(const Duration(seconds: 90));
    final data = _decode(response.body);
    if (response.statusCode >= 400 || data['success'] == false) {
      throw RecognitionException(
        _errorText(data) ?? 'Chat failed (${response.statusCode}).',
      );
    }
    return data;
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  String? _errorText(Map<String, dynamic> data) {
    final errors = data['errors'];
    if (errors is Map && errors.isNotEmpty) {
      return errors.values.first.toString();
    }
    if (data['detail'] != null) return data['detail'].toString();
    return null;
  }
}
