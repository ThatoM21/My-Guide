import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_session.dart';

class UserApi {
  static bool unauthorized = false;

  static Future<Map<String, dynamic>?> currentUser() async {
    unauthorized = false;
    final response = await AuthSession.send(
      (headers) => http.get(ApiConfig.auth('/api/users/me/'), headers: headers),
    );
    if (response.statusCode == 401) {
      unauthorized = true;
      return null;
    }
    throwIfFailed(response);
    return decodeJsonMap(response.body);
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    final response = await AuthSession.send(
      (headers) => http.patch(
        ApiConfig.auth('/api/users/me/'),
        headers: headers,
        body: jsonEncode({
          'first_name': firstName,
          'last_name': lastName,
          'phone_number': phone,
        }),
      ),
    );
    throwIfFailed(response);
    return decodeJsonMap(response.body);
  }
}

String displayNameOf(Map<String, dynamic>? user) {
  if (user == null) return '';
  final name = '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
  if (name.isNotEmpty) return name;
  return user['username']?.toString() ?? '';
}
