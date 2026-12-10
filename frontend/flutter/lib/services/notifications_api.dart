import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_api.dart';

class NotificationsApiException implements Exception {
  const NotificationsApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NotificationsApi {
  static final http.Client _client = http.Client();

  static Future<List<Map<String, dynamic>>> getUnreadNotifications() async {
    final response = await _client
        .get(ApiConfig.endpoint('notifications'), headers: _authorizedHeaders())
        .timeout(const Duration(seconds: 15));
    final body = _decodeResponse(response);
    _ensureSuccess(response, body, 'Failed to retrieve notifications.');

    if (body is! List) {
      throw const FormatException(
        'The API returned an invalid notifications list.',
      );
    }
    return body.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'The API returned an invalid notification.',
        );
      }
      return item;
    }).toList();
  }

  static Future<void> markAsRead(int notificationId) async {
    final response = await _client
        .patch(
          ApiConfig.endpoint('notifications/$notificationId/read'),
          headers: _authorizedHeaders(),
        )
        .timeout(const Duration(seconds: 15));
    final body = _decodeResponse(response);
    _ensureSuccess(response, body, 'Failed to mark the notification as read.');
  }

  static Map<String, String> _authorizedHeaders() {
    final token = AuthApi.accessToken;
    if (token == null || token.isEmpty) {
      throw const NotificationsApiException('Please log in to continue.');
    }
    return {'Authorization': 'Bearer $token'};
  }

  static dynamic _decodeResponse(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return <String, dynamic>{};
    }
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/json')) {
      throw NotificationsApiException(
        'The API returned a non-JSON response (HTTP ${response.statusCode}).',
      );
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  static void _ensureSuccess(
    http.Response response,
    dynamic body,
    String fallback,
  ) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    final message = body is Map<String, dynamic> ? body['message'] : null;
    throw NotificationsApiException(
      message is String && message.isNotEmpty ? message : fallback,
    );
  }
}
