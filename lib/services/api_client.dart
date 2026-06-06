import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// Callback type for handling authentication failures
typedef AuthFailureCallback = void Function();

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
  
  bool get isAuthError => statusCode == 401;

  @override
  String toString() => 'ApiException: $message (status: $statusCode)';
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.token,
    this.onAuthFailure,
  }) : _client = http.Client();

  final String baseUrl;
  final String token;
  final VoidCallback? onAuthFailure;
  final http.Client _client;
  
  // Timeout for API requests - prevents hanging
  static const Duration _timeout = Duration(seconds: 15);

  Map<String, String> get _headers {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? queryParams}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    debugPrint('[Admin API] GET $uri');
    final response = await _client.get(uri, headers: _headers).timeout(_timeout);
    debugPrint('[Admin API] Response ${response.statusCode}');
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[Admin API] POST $uri');
    final response = await _client.post(
      uri,
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    ).timeout(_timeout);
    debugPrint('[Admin API] Response ${response.statusCode}');
    return _handleResponse(response);
  }

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[Admin API] PUT $uri');
    final response = await _client.put(
      uri,
      headers: _headers,
      body: body != null ? jsonEncode(body) : null,
    ).timeout(_timeout);
    debugPrint('[Admin API] Response ${response.statusCode}');
    return _handleResponse(response);
  }

  Future<void> delete(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[Admin API] DELETE $uri');
    final response = await _client
        .delete(
          uri,
          headers: _headers,
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(_timeout);
    _handleResponse(response);
  }

  /// Upload a file with multipart request
  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String fieldName,
    required List<int> fileBytes,
    required String filename,
    Map<String, String>? fields,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    debugPrint('[Admin API] UPLOAD $uri (${fileBytes.length} bytes)');
    
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    
    // Determine content type from filename extension
    String contentType = 'application/octet-stream';
    final ext = filename.toLowerCase().split('.').last;
    if (ext == 'jpg' || ext == 'jpeg') {
      contentType = 'image/jpeg';
    } else if (ext == 'png') {
      contentType = 'image/png';
    } else if (ext == 'gif') {
      contentType = 'image/gif';
    } else if (ext == 'webp') {
      contentType = 'image/webp';
    }
    
    // Add file with content type
    request.files.add(http.MultipartFile.fromBytes(
      fieldName,
      fileBytes,
      filename: filename,
      contentType: MediaType.parse(contentType),
    ));
    
    // Add additional fields
    if (fields != null) {
      request.fields.addAll(fields);
    }
    
    final streamedResponse = await request.send().timeout(_timeout);
    final response = await http.Response.fromStream(streamedResponse);
    debugPrint('[Admin API] Upload Response ${response.statusCode}: ${response.body}');
    return _handleResponse(response);
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) {
        return {};
      }
      try {
        // Use deep conversion for proper type handling in minified builds
        final decoded = jsonDecode(response.body);
        return _deepConvert(decoded);
      } catch (e) {
        debugPrint('[Admin API] JSON decode error: $e');
        throw ApiException('Invalid JSON response', statusCode: response.statusCode);
      }
    } else {
      String message = 'Request failed';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final errorBody = _deepConvert(decoded);
          message = errorBody['message']?.toString() ?? message;
        }
      } catch (_) {
        message = response.body.isNotEmpty ? response.body : message;
      }
      debugPrint('[Admin API] Error ${response.statusCode}: $message');
      if (response.statusCode == 401) {
        onAuthFailure?.call();
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
  }

  /// Deep convert JSON to properly typed Dart objects
  /// Handles nested Maps and Lists recursively for minified builds
  Map<String, dynamic> _deepConvert(dynamic value) {
    if (value is Map) {
      return value.map<String, dynamic>(
        (key, val) => MapEntry(key.toString(), _deepConvertValue(val)),
      );
    }
    return {'data': _deepConvertValue(value)};
  }

  dynamic _deepConvertValue(dynamic value) {
    if (value is Map) {
      return value.map<String, dynamic>(
        (key, val) => MapEntry(key.toString(), _deepConvertValue(val)),
      );
    } else if (value is List) {
      return value.map((item) => _deepConvertValue(item)).toList();
    }
    return value;
  }
}
