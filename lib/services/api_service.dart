import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'dart:io';

/// Thrown when a URL source blocks the server from downloading the video.
class SourceBlockedException implements Exception {
  final String message;
  const SourceBlockedException(this.message);
  @override
  String toString() => message;
}

class ApiService {
  // ─────────────────────────────────────────────────────────────────────────
  // TODO: Replace this URL with the real backend once the API is ready.
  // You can also override at build time with:
  //   --dart-define=API_BASE_URL=https://your-backend.example.com/api
  // ─────────────────────────────────────────────────────────────────────────
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://your-api-endpoint.com/api', // ← swap this out
  );

  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 300),
      sendTimeout: const Duration(seconds: 300),
      headers: {
        'Connection': 'keep-alive',
        'Accept': 'application/json',
      },
    ));

    if (!kIsWeb) {
      (_dio.httpClientAdapter as IOHttpClientAdapter).onHttpClientCreate = (client) {
        client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
        return client;
      };
    }
  }

  /// Analyze a single image or video file.
  /// Resizes images >6 MB to max 1920px before uploading.
  Future<Map<String, dynamic>> analyzeMedia(XFile file) async {
    try {
      await _dio.get('/health', options: Options(validateStatus: (status) => true));
    } catch (_) {}

    Uint8List? resizedBytes;
    if (!kIsWeb) {
      final fileSize = await File(file.path).length();
      if (fileSize > 6 * 1024 * 1024) {
        resizedBytes = await FlutterImageCompress.compressWithFile(
          file.path,
          minWidth: 1920,
          minHeight: 1920,
          quality: 88,
        );
      }
    }

    int retryCount = 0;
    const int maxRetries = 2;

    while (retryCount <= maxRetries) {
      try {
        FormData formData;
        if (kIsWeb) {
          formData = FormData.fromMap({
            'file': MultipartFile.fromBytes(await file.readAsBytes(), filename: file.name),
          });
        } else if (resizedBytes != null) {
          formData = FormData.fromMap({
            'file': MultipartFile.fromBytes(resizedBytes, filename: file.name),
          });
        } else {
          formData = FormData.fromMap({
            'file': await MultipartFile.fromFile(file.path, filename: file.name),
          });
        }

        final response = await _dio.post('/analyze', data: formData);
        if (response.statusCode == 200) return response.data;
        throw Exception('Server error (${response.statusCode})');
      } catch (e) {
        retryCount++;
        if (retryCount > maxRetries) throw Exception(_friendlyError(e));
        await Future.delayed(Duration(seconds: 2 * retryCount));
      }
    }
    throw Exception('Unknown connectivity error');
  }

  /// Send 3 pre-extracted video frames (JPEG bytes) to /analyze/frames.
  /// ~500 KB upload instead of 10–20 MB full video.
  Future<Map<String, dynamic>> analyzeVideoFrames(List<Uint8List> frames) async {
    try {
      await _dio.get('/health', options: Options(validateStatus: (status) => true));
    } catch (_) {}

    int retryCount = 0;
    const int maxRetries = 2;

    while (retryCount <= maxRetries) {
      try {
        final formData = FormData.fromMap({
          for (int i = 0; i < frames.length; i++)
            'frame${i + 1}': MultipartFile.fromBytes(frames[i], filename: 'frame_${i + 1}.jpg'),
        });

        final response = await _dio.post('/analyze/frames', data: formData);
        if (response.statusCode == 200) return response.data;
        throw Exception('Server error (${response.statusCode})');
      } catch (e) {
        retryCount++;
        if (retryCount > maxRetries) throw Exception(_friendlyError(e));
        await Future.delayed(Duration(seconds: 2 * retryCount));
      }
    }
    throw Exception('Unknown connectivity error');
  }

  /// Analyze media from a remote URL (YouTube, Instagram, etc.).
  Future<Map<String, dynamic>> analyzeUrl(String url) async {
    try {
      await _dio.get('/health', options: Options(validateStatus: (status) => true));
    } catch (_) {}

    int retryCount = 0;
    const int maxRetries = 2;

    while (retryCount <= maxRetries) {
      try {
        final response = await _dio.post('/analyze/url', data: {'url': url});
        if (response.statusCode == 200) return response.data;
        throw Exception('Server error (${response.statusCode})');
      } catch (e) {
        retryCount++;
        if (retryCount > maxRetries) {
          final msg = _friendlyError(e);
          final lower = msg.toLowerCase();
          if (lower.contains('login required') ||
              lower.contains('rate-limit') ||
              lower.contains('blocked') ||
              lower.contains('not available')) {
            throw SourceBlockedException(
              'The server could not download this URL. '
              'Try saving the video to your gallery and uploading directly.',
            );
          }
          throw Exception(msg);
        }
        await Future.delayed(Duration(seconds: 2 * retryCount));
      }
    }
    throw Exception('Unknown connectivity error');
  }

  String _friendlyError(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map<String, dynamic> && data['error'] != null) return data['error'].toString();
      if (data is String && data.isNotEmpty) return data;
      if (e.type == DioExceptionType.connectionTimeout) return 'Connection timed out. Check your internet.';
    }
    return e.toString();
  }
}
