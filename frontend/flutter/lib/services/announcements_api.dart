import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'auth_api.dart';

class AnnouncementsApiException implements Exception {
  const AnnouncementsApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AnnouncementsApi {
  static final http.Client _client = http.Client();

  static Future<List<Map<String, dynamic>>> getAnnouncements() async {
    final response = await _client
        .get(ApiConfig.endpoint('announcements'), headers: _authorizedHeaders())
        .timeout(const Duration(seconds: 15));
    final body = _decodeResponse(response);
    _ensureSuccess(response, body, 'Failed to retrieve announcements.');

    if (body is! List) {
      throw const FormatException(
        'The API returned an invalid announcement list.',
      );
    }
    return body.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'The API returned an invalid announcement.',
        );
      }
      return item;
    }).toList();
  }

  static Future<void> createAnnouncement({
    required String title,
    required String content,
    required bool isEmergency,
  }) async {
    await _sendMutation(
      method: 'POST',
      endpoint: 'announcements',
      title: title,
      content: content,
      isEmergency: isEmergency,
    );
  }

  static Future<void> updateAnnouncement({
    required int id,
    required String title,
    required String content,
    required bool isEmergency,
  }) async {
    await _sendMutation(
      method: 'PUT',
      endpoint: 'announcements/$id',
      title: title,
      content: content,
      isEmergency: isEmergency,
    );
  }

  static Future<void> deleteAnnouncement(int id) async {
    final response = await _client
        .delete(
          ApiConfig.endpoint('announcements/$id'),
          headers: _authorizedHeaders(),
        )
        .timeout(const Duration(seconds: 15));
    final body = _decodeResponse(response);
    _ensureSuccess(response, body, 'Failed to delete announcement.');
  }

  static Future<void> _sendMutation({
    required String method,
    required String endpoint,
    required String title,
    required String content,
    required bool isEmergency,
  }) async {
    final uri = ApiConfig.endpoint(endpoint);
    final headers = {
      ..._authorizedHeaders(),
      'Content-Type': 'application/json',
    };
    final bodyJson = jsonEncode({
      'title': title,
      'content': content,
      'is_emergency': isEmergency,
    });

    final response = method == 'POST'
        ? await _client
              .post(uri, headers: headers, body: bodyJson)
              .timeout(const Duration(seconds: 15))
        : await _client
              .put(uri, headers: headers, body: bodyJson)
              .timeout(const Duration(seconds: 15));
    final body = _decodeResponse(response);
    _ensureSuccess(response, body, 'Failed to save announcement.');
  }

  static Map<String, String> _authorizedHeaders() {
    final token = AuthApi.accessToken;
    if (token == null || token.isEmpty) {
      throw const AnnouncementsApiException('Please log in to continue.');
    }
    return {'Authorization': 'Bearer $token'};
  }

  static dynamic _decodeResponse(http.Response response) {
    if (response.bodyBytes.isEmpty) return <String, dynamic>{};
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (!contentType.contains('application/json')) {
      throw AnnouncementsApiException(
        'The API returned a non-JSON response (HTTP ${response.statusCode}).',
      );
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw FormatException('The API returned invalid JSON: $error');
    }
  }

  static void _ensureSuccess(
    http.Response response,
    dynamic body,
    String fallback,
  ) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    final message = body is Map<String, dynamic> ? body['message'] : null;
    throw AnnouncementsApiException(
      message is String && message.isNotEmpty ? message : fallback,
    );
  }
}
