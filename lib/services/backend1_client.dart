import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'api_error.dart';

/// One chat turn sent to Backend 1 as history.
class ChatTurn {
  const ChatTurn(this.role, this.content);
  final String role; // "user" or "assistant"
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

class GeneratedImage {
  const GeneratedImage(this.bytes, this.width, this.height, this.seconds);
  final Uint8List bytes;
  final int width;
  final int height;
  final double seconds;
}

/// Backend 1: the laptop on the LAN (SmolLM2 chat + Stable Diffusion images).
class Backend1Client {
  Backend1Client(this.baseUrl, {http.Client? client}) : _http = client ?? http.Client();

  String baseUrl;
  final http.Client _http;
  static const name = 'Backend 1';

  /// POST /api/chat {message, history} -> reply text.
  Future<String> chat(String message, List<ChatTurn> history) async {
    final url = joinUrl(baseUrl, '/api/chat');
    try {
      final res = await _http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': message,
              'history': history.map((t) => t.toJson()).toList(),
            }),
          )
          .timeout(AppConfig.chatTimeout);
      checkResponse(res, res.body, name);
      return (jsonDecode(res.body) as Map)['reply'] as String;
    } catch (e) {
      throw friendlyError(e, name, baseUrl);
    }
  }

  /// POST /api/generate-image {prompt} -> PNG bytes and size.
  Future<GeneratedImage> generateImage(String prompt) async {
    final url = joinUrl(baseUrl, '/api/generate-image');
    try {
      final res = await _http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'prompt': prompt}),
          )
          .timeout(AppConfig.imageTimeout);
      checkResponse(res, res.body, name);
      final json = jsonDecode(res.body) as Map;
      return GeneratedImage(
        base64Decode(json['image_base64'] as String),
        (json['width'] as num).toInt(),
        (json['height'] as num).toInt(),
        (json['seconds'] as num).toDouble(),
      );
    } catch (e) {
      throw friendlyError(e, name, baseUrl);
    }
  }

  /// GET /api/health -> true when the server answers "ok".
  Future<bool> health() async {
    final res = await _http.get(joinUrl(baseUrl, '/api/health')).timeout(AppConfig.healthTimeout);
    return res.statusCode == 200;
  }
}
