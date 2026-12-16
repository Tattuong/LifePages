import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class TripError implements Exception {
  final String message;
  final int? status;
  const TripError(this.message, [this.status]);
  @override
  String toString() => message;
}

class TripApi {
  static const baseUrl = 'https://trip-api.blwsmartware.net/api/v1';
  static const gameCode = String.fromEnvironment(
    'GAME_CODE',
    defaultValue: 'com.LifePagesMNG.LifePages',
  );
  final http.Client _client;
  TripApi({http.Client? client}) : _client = client ?? http.Client();

  Future<Object?> request(String path,
      {String? token, Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = {
      if (token != null) 'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json',
    };
    try {
      final response = await (body == null
              ? _client.get(uri, headers: headers)
              : _client.post(uri, headers: headers, body: jsonEncode(body)))
          .timeout(const Duration(seconds: 10));
      Object? payload;
      try {
        payload = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw TripError('Unexpected server response.', response.statusCode);
      }
      if (payload is Map &&
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          payload['success'] == true) {
        return payload['data'];
      }
      final message = payload is Map ? payload['message'] : null;
      final first = message is List ? message.firstOrNull : message;
      throw TripError(
          first is String ? first : 'Request failed. Please try again.',
          response.statusCode);
    } on TimeoutException {
      throw const TripError('Request timed out. Try again.');
    } on http.ClientException {
      throw const TripError('Check your connection and try again.');
    }
  }

  Future<Set<String>> activePacks() async {
    final packs =
        await request('/games/${Uri.encodeComponent(gameCode)}/packs');
    if (packs is! List) throw const TripError('Could not load packs.');
    return packs
        .whereType<Map>()
        .where((p) => p['isActive'] != false)
        .map((p) => p['packId'])
        .whereType<String>()
        .toSet();
  }

  void close() => _client.close();
}
