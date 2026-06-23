import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/recognition_result.dart';

class RecognitionService {
  // ตั้งค่า URL หลังบ้าน Python ที่นี่
  static const String _baseUrl = 'http://192.168.10.3:8000';
  static const String _recognizeEndpoint = '/api/users/detector';
  static const Duration _requestTimeout = Duration(minutes: 3);

  /// ส่งรูปจากไฟล์ไปยัง Backend
  static Future<RecognitionResult> recognizeFromFile(File imageFile) async {
    try {
      final uri = Uri.parse('$_baseUrl$_recognizeEndpoint');
      final request = http.MultipartRequest('POST', uri);
      final file = await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: 'upload.jpg',
      );

      request.files.add(file);

      request.headers.addAll({'Accept': 'application/json'});
      _logMultipartRequest(
        request,
        source: 'file',
        sourceDetail: imageFile.path,
      );

      final streamedResponse = await request.send().timeout(_requestTimeout);
      final response = await http.Response.fromStream(streamedResponse);
      _logResponse(response);
      return _parseResponse(response);
    } on SocketException {
      throw RecognitionException(
        'ไม่สามารถเชื่อมต่อกับเซิร์ฟเวอร์ได้ กรุณาตรวจสอบการเชื่อมต่อ',
      );
    } on TimeoutException {
      throw RecognitionException('หมดเวลาการเชื่อมต่อ กรุณาลองใหม่อีกครั้ง');
    } catch (e) {
      throw RecognitionException('เกิดข้อผิดพลาด: ${e.toString()}');
    }
  }

  /// ส่งรูปจาก Bytes (จากกล้อง) ไปยัง Backend
  static Future<RecognitionResult> recognizeFromBytes(
    Uint8List imageBytes,
    String filename,
  ) async {
    try {
      final uri = Uri.parse('$_baseUrl$_recognizeEndpoint');
      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
      );

      request.headers.addAll({'Accept': 'application/json'});
      _logMultipartRequest(
        request,
        source: 'bytes',
        sourceDetail: '$filename (${imageBytes.length} bytes)',
      );

      final streamedResponse = await request.send().timeout(_requestTimeout);
      final response = await http.Response.fromStream(streamedResponse);
      _logResponse(response);

      return _parseResponse(response);
    } on SocketException {
      throw RecognitionException(
        'ไม่สามารถเชื่อมต่อกับเซิร์ฟเวอร์ได้ กรุณาตรวจสอบการเชื่อมต่อ',
      );
    } on TimeoutException {
      throw RecognitionException('หมดเวลาการเชื่อมต่อ กรุณาลองใหม่อีกครั้ง');
    } catch (e) {
      throw RecognitionException('เกิดข้อผิดพลาด: ${e.toString()}');
    }
  }

  static void _logMultipartRequest(
    http.MultipartRequest request, {
    required String source,
    required String sourceDetail,
  }) {
    final files = request.files
        .map(
          (file) =>
              '{field: ${file.field}, filename: ${file.filename}, '
              'length: ${file.length} bytes, contentType: ${file.contentType}}',
        )
        .join(', ');

    developer.log(
      'Sending multipart request\n'
      'method: ${request.method}\n'
      'url: ${request.url}\n'
      'source: $source\n'
      'sourceDetail: $sourceDetail\n'
      'headers: ${request.headers}\n'
      'fields: ${request.fields}\n'
      'files: [$files]',
      name: 'RecognitionService',
    );
  }

  static void _logResponse(http.Response response) {
    debugPrint(
      '[RecognitionService] Backend response\n'
      'statusCode: ${response.statusCode}\n'
      'headers: ${response.headers}\n'
      'body: ${_truncate(response.body)}',
    );

    developer.log(
      'Response received\n'
      'statusCode: ${response.statusCode}\n'
      'headers: ${response.headers}\n'
      'body: ${_truncate(response.body)}',
      name: 'RecognitionService',
    );
  }

  static String _truncate(String text) {
    const maxLength = 800;
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...<truncated>';
  }

  static RecognitionResult _parseResponse(http.Response response) {
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      return RecognitionResult.fromJson(json);
    } else if (response.statusCode == 404) {
      return RecognitionResult(
        found: false,
        name: 'ไม่พบข้อมูลในระบบ',
        percent: 0.0,
      );
    } else {
      throw RecognitionException(
        'เซิร์ฟเวอร์ตอบกลับด้วย code ${response.statusCode}',
      );
    }
  }
}

class RecognitionException implements Exception {
  final String message;
  RecognitionException(this.message);

  @override
  String toString() => message;
}
