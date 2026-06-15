import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'dart:io' as dart_io;

class UploadService {
  static const String _workerUrl = 'https://sheekar-upload.ahmadabdullsalam033.workers.dev';
  static const String _secretKey = 'sheekar2025secretkey';
  static const int _chunkSize = 50 * 1024 * 1024; // 50MB

  // Upload image bytes
  static Future<String?> uploadImage({
    required Uint8List imageBytes,
    String fileName = 'image.jpg',
    Function(double)? onProgress,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    final uniqueName = 'images/${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}.$ext';
    return _uploadBytes(bytes: imageBytes, fileName: uniqueName, contentType: 'image/jpeg', onProgress: onProgress);
  }

  // Upload video from bytes (web)
  static Future<String?> uploadVideo({
    required Uint8List videoBytes,
    String fileName = 'video.mp4',
    Function(double)? onProgress,
  }) async {
    final ext = fileName.split('.').last.toLowerCase();
    final uniqueName = 'videos/${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}.$ext';
    if (videoBytes.length > _chunkSize) {
      return _uploadMultipartBytes(bytes: videoBytes, fileName: uniqueName, onProgress: onProgress);
    }
    return _uploadBytes(bytes: videoBytes, fileName: uniqueName, contentType: 'video/mp4', onProgress: onProgress);
  }

  // Upload video from file path (mobile iOS/Android)
  static Future<String?> uploadVideoFromPath({
    required String filePath,
    String fileName = 'video.mp4',
    Function(double)? onProgress,
  }) async {
    try {
      final file = dart_io.File(filePath);
      final fileSize = await file.length();
      final ext = filePath.split('.').last.toLowerCase();
      final uniqueName = 'videos/${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}.$ext';
      debugPrint('Uploading from path: $filePath ($fileSize bytes)');
      debugPrint('Will use multipart: ${fileSize > _chunkSize}');

      if (fileSize <= _chunkSize) {
        final bytes = await file.readAsBytes();
        final ct = filePath.endsWith('.mov') ? 'video/quicktime' : 'video/mp4';
      return _uploadBytes(bytes: bytes, fileName: uniqueName, contentType: ct, onProgress: onProgress);
      } else {
        return _uploadMultipartPath(file: file, fileName: uniqueName, fileSize: fileSize, onProgress: onProgress, contentType: filePath.endsWith('.mov') ? 'video/quicktime' : 'video/mp4');
      }
    } catch (e) {
      debugPrint('uploadVideoFromPath error: $e');
      return null;
    }
  }

  // Simple PUT upload
  static Future<String?> _uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    Function(double)? onProgress,
  }) async {
    try {
      onProgress?.call(0.1);
      final uri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}');
      final response = await http.put(uri,
        headers: {'Content-Type': contentType}, body: bytes)
        .timeout(const Duration(seconds: 300));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          onProgress?.call(1.0);
          return data['url'] as String;
        }
      }
      debugPrint('Upload failed: ${response.statusCode} ${response.body}');
      return null;
    } catch (e) {
      debugPrint('_uploadBytes error: $e');
      return null;
    }
  }

  // Multipart upload from bytes
  static Future<String?> _uploadMultipartBytes({
    required Uint8List bytes,
    required String fileName,
    Function(double)? onProgress,
  }) async {
    try {
      onProgress?.call(0.02);
      final totalParts = (bytes.length / _chunkSize).ceil();

      final createUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=createMultipart');
      final createResp = await http.post(createUri).timeout(const Duration(seconds: 30));
      final uploadId = json.decode(createResp.body)['uploadId'] as String;

      final parts = <Map<String, dynamic>>[];
      for (int i = 0; i < totalParts; i++) {
        final start = i * _chunkSize;
        final end = (start + _chunkSize) > bytes.length ? bytes.length : (start + _chunkSize);
        final chunk = bytes.sublist(start, end);
        final partUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=uploadPart&uploadId=${Uri.encodeComponent(uploadId)}&partNumber=${i + 1}');
        final partResp = await http.put(partUri, headers: {'Content-Type': 'video/mp4'}, body: chunk).timeout(const Duration(seconds: 300));
        if (partResp.statusCode != 200) return null;
        final partData = json.decode(partResp.body);
        parts.add({'partNumber': partData['partNumber'], 'etag': partData['etag']});
        onProgress?.call((i + 1) / totalParts * 0.95);
      }

      final completeUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=completeMultipart&uploadId=${Uri.encodeComponent(uploadId)}');
      final completeResp = await http.post(completeUri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'parts': parts})).timeout(const Duration(seconds: 60));
      if (completeResp.statusCode == 200) {
        final data = json.decode(completeResp.body);
        if (data['success'] == true) { onProgress?.call(1.0); return data['url'] as String; }
      }
      return null;
    } catch (e) {
      debugPrint('_uploadMultipartBytes error: $e');
      return null;
    }
  }

  // Multipart upload from file path
  static Future<String?> _uploadMultipartPath({
    required dart_io.File file,
    required String fileName,
    required int fileSize,
    Function(double)? onProgress,
    String contentType = 'video/mp4',
  }) async {
    try {
      onProgress?.call(0.02);
      final totalParts = (fileSize / _chunkSize).ceil();

      final createUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=createMultipart');
      final createResp = await http.post(createUri).timeout(const Duration(seconds: 30));
      final uploadId = json.decode(createResp.body)['uploadId'] as String;

      final parts = <Map<String, dynamic>>[];
      final raf = await file.open();

      for (int i = 0; i < totalParts; i++) {
        final start = i * _chunkSize;
        final chunkSize = ((start + _chunkSize) > fileSize ? fileSize : (start + _chunkSize)) - start;
        await raf.setPosition(start);
        final chunk = await raf.read(chunkSize);
        final partUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=uploadPart&uploadId=${Uri.encodeComponent(uploadId)}&partNumber=${i + 1}');
        final partResp = await http.put(partUri, headers: {'Content-Type': 'video/mp4'}, body: chunk).timeout(const Duration(seconds: 300));
        if (partResp.statusCode != 200) { await raf.close(); return null; }
        final partData = json.decode(partResp.body);
        parts.add({'partNumber': partData['partNumber'], 'etag': partData['etag']});
        onProgress?.call((i + 1) / totalParts * 0.95);
        debugPrint('Part ${i+1}/$totalParts uploaded');
      }
      await raf.close();
      debugPrint('All parts uploaded, completing...');

      final completeUri = Uri.parse('$_workerUrl?key=$_secretKey&file=${Uri.encodeComponent(fileName)}&action=completeMultipart&uploadId=${Uri.encodeComponent(uploadId)}');
      final completeResp = await http.post(completeUri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'parts': parts})).timeout(const Duration(seconds: 60));
      debugPrint('Complete response: \${completeResp.statusCode} \${completeResp.body}');
      if (completeResp.statusCode == 200) {
        final data = json.decode(completeResp.body);
        if (data['success'] == true) { onProgress?.call(1.0); debugPrint('Upload complete: \${data["url"]}'); return data['url'] as String; }
      }
      return null;
    } catch (e) {
      debugPrint('_uploadMultipartPath error: \$e');
      return null;
    }
  }
}
