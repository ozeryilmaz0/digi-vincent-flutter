import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'api_error.dart';

class ImageInfoResult {
  const ImageInfoResult(this.width, this.height, this.format, this.mode, this.sizeBytes);
  final int width;
  final int height;
  final String format;
  final String mode;
  final int sizeBytes;

  String get summary =>
      '$width × $height px · $format · $mode · ${(sizeBytes / 1024).toStringAsFixed(0)} KB';
}

/// Backend 2: Django in a Docker container on the Azure VM ("colorize" actions).
class Backend2Client {
  Backend2Client(this.baseUrl, {http.Client? client}) : _http = client ?? http.Client();

  String baseUrl;
  final http.Client _http;
  static const name = 'Backend 2';

  Future<http.Response> _postImage(String path, Uint8List png) async {
    final request = http.MultipartRequest('POST', joinUrl(baseUrl, path))
      ..files.add(http.MultipartFile.fromBytes('image', png, filename: 'painting.png'));
    final streamed = await _http.send(request).timeout(AppConfig.cloudTimeout);
    return http.Response.fromStream(streamed);
  }

  /// POST /get/resolution (multipart "image") -> width, height, format, mode, size.
  Future<ImageInfoResult> getResolution(Uint8List png) async {
    try {
      final res = await _postImage('/get/resolution', png);
      checkResponse(res, res.body, name);
      final j = jsonDecode(res.body) as Map;
      return ImageInfoResult(
        (j['width'] as num).toInt(),
        (j['height'] as num).toInt(),
        j['format'].toString(),
        j['mode'].toString(),
        (j['size_bytes'] as num).toInt(),
      );
    } catch (e) {
      throw friendlyError(e, name, baseUrl);
    }
  }

  /// POST /convert/grayscale (multipart "image") -> grayscale PNG bytes.
  Future<Uint8List> convertGrayscale(Uint8List png) async {
    try {
      final res = await _postImage('/convert/grayscale', png);
      checkResponse(res, res.body, name);
      return res.bodyBytes;
    } catch (e) {
      throw friendlyError(e, name, baseUrl);
    }
  }

  /// GET /health/ -> true when the container answers.
  Future<bool> health() async {
    final res = await _http.get(joinUrl(baseUrl, '/health/')).timeout(AppConfig.healthTimeout);
    return res.statusCode == 200;
  }
}
