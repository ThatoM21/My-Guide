import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthSession {
  static const _storage = FlutterSecureStorage();
  static const accessKey = 'access';
  static const refreshKey = 'refresh';

  static Future<void> saveTokens({
    required String access,
    String? refresh,
  }) async {
    await _storage.write(key: accessKey, value: access);
    if (refresh != null && refresh.isNotEmpty) {
      await _storage.write(key: refreshKey, value: refresh);
    }
  }

  static Future<String?> accessToken() => _storage.read(key: accessKey);

  static Future<void> clear() => _storage.deleteAll();

  static Map<String, String> jsonHeaders(String? token) {
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<bool> refreshAccess() async {
    final refresh = await _storage.read(key: refreshKey);
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final response = await http.post(
        ApiConfig.auth('/api/token/refresh/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refresh}),
      );
      if (response.statusCode != 200) {
        await clear();
        return false;
      }
      final data = jsonDecode(response.body);
      if (data is! Map || data['access'] == null) {
        await clear();
        return false;
      }
      await saveTokens(
        access: data['access'].toString(),
        refresh: data['refresh']?.toString(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<http.Response> send(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    var token = await accessToken();
    var response = await request(jsonHeaders(token));
    if (response.statusCode == 401 && await refreshAccess()) {
      token = await accessToken();
      response = await request(jsonHeaders(token));
    }
    return response;
  }
}

Map<String, dynamic> decodeJsonMap(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } catch (_) {}
  return {};
}

String? apiErrorMessage(Map<String, dynamic> data) {
  final detail = data['detail'];
  if (detail != null) return detail.toString();
  if (data.isEmpty) return null;
  final first = data.values.first;
  if (first is List && first.isNotEmpty) return first.first.toString();
  if (first is Map && first.isNotEmpty) {
    final nested = first.values.first;
    if (nested is List && nested.isNotEmpty) return nested.first.toString();
    return nested.toString();
  }
  return first.toString();
}

void throwIfFailed(http.Response response) {
  if (response.statusCode < 400) return;
  final data = decodeJsonMap(response.body);
  throw ApiException(
    apiErrorMessage(data) ?? 'Request failed (${response.statusCode}).',
  );
}
