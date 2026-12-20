import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// An error with a message that can be shown to the user as-is.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Turns low-level network errors into friendly messages.
ApiException friendlyError(Object error, String backendName, String url) {
  if (error is ApiException) return error;
  if (error is TimeoutException) {
    return ApiException('$backendName did not answer in time ($url).');
  }
  if (error is SocketException || error is http.ClientException) {
    return ApiException(
      'Cannot reach $backendName at $url. Is it running and is the phone on the right network?',
    );
  }
  return ApiException('$backendName error: $error');
}

/// Throws an [ApiException] with the server's {"error": "..."} text for non-2xx responses.
void checkResponse(http.BaseResponse res, String body, String backendName) {
  if (res.statusCode >= 200 && res.statusCode < 300) return;
  String detail = 'HTTP ${res.statusCode}';
  try {
    final json = jsonDecode(body);
    if (json is Map && json['error'] != null) detail = json['error'].toString();
  } catch (_) {
    // Not JSON: keep the status code.
  }
  throw ApiException('$backendName: $detail');
}

/// Joins a base URL and a path without double slashes.
Uri joinUrl(String base, String path) {
  final b = base.trim().replaceAll(RegExp(r'/+$'), '');
  return Uri.parse('$b$path');
}
