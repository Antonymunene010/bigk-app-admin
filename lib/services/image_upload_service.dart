import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import 'admin_auth_service.dart';

class ImageUploadService {
  static Future<Map<String, dynamic>> createProductWithImage({
    required String name,
    required String category,
    required String price,
    required int inventory,
    required String status,
    String? description,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/mall/products');
    final request = http.MultipartRequest('POST', uri);

    // Add headers - use session token
    final token = AdminAuthService().currentSession?.token;
    if (token == null) {
      throw Exception('Not authenticated. Please login again.');
    }
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    // Add fields
    request.fields['name'] = name;
    request.fields['category'] = category;
    request.fields['price'] = price;
    request.fields['inventory'] = inventory.toString();
    request.fields['status'] = status;
    if (description != null && description.isNotEmpty) {
      request.fields['description'] = description;
    }

    // Add image if provided
    if (imageBytes != null && imageName != null) {
      final multipartFile = http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: imageName,
        contentType: MediaType('image', _getImageExtension(imageName)),
      );
      request.files.add(multipartFile);
    }

    debugPrint('[ImageUploadService] Sending request to: $uri');
    debugPrint('[ImageUploadService] Fields: ${request.fields}');
    debugPrint('[ImageUploadService] Files: ${request.files.length}');
    
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    debugPrint('[ImageUploadService] Response status: ${response.statusCode}');
    debugPrint('[ImageUploadService] Response body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final responseData = json.decode(response.body);
        debugPrint('[ImageUploadService] Success! Product created.');
        return {'success': true, 'statusCode': response.statusCode, 'data': responseData};
      } catch (e) {
        debugPrint('[ImageUploadService] Warning: Could not parse response as JSON');
        return {'success': true, 'statusCode': response.statusCode};
      }
    } else {
      debugPrint('[ImageUploadService] ERROR: ${response.statusCode}');
      debugPrint('[ImageUploadService] Error body: ${response.body}');
      
      if (response.statusCode == 401) {
        await AdminAuthService().handleAuthFailure();
      }
      // Try to parse error message from JSON
      try {
        final errorData = json.decode(response.body);
        final errorMessage = errorData['message'] ?? response.body;
        throw Exception('Failed to create product: $errorMessage');
      } catch (e) {
        throw Exception('Failed to create product: ${response.statusCode} - ${response.body}');
      }
    }
  }

  static Future<Map<String, dynamic>> updateProductWithImage({
    required String productId,
    String? name,
    String? category,
    String? price,
    int? inventory,
    String? status,
    String? description,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/mall/products/$productId');
    final request = http.MultipartRequest('POST', uri);

    // Add headers - use session token
    final token = AdminAuthService().currentSession?.token;
    if (token == null) {
      throw Exception('Not authenticated. Please login again.');
    }
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    request.headers['X-HTTP-Method-Override'] = 'PUT'; // For Laravel PUT override

    // Add fields only if provided
    if (name != null) request.fields['name'] = name;
    if (category != null) request.fields['category'] = category;
    if (price != null) request.fields['price'] = price;
    if (inventory != null) request.fields['inventory'] = inventory.toString();
    if (status != null) request.fields['status'] = status;
    if (description != null) request.fields['description'] = description;

    // Add image if provided
    if (imageBytes != null && imageName != null) {
      final multipartFile = http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: imageName,
        contentType: MediaType('image', _getImageExtension(imageName)),
      );
      request.files.add(multipartFile);
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return {'success': true, 'statusCode': response.statusCode};
    } else {
      if (response.statusCode == 401) {
        await AdminAuthService().handleAuthFailure();
      }
      throw Exception('Failed to update product: ${response.statusCode} ${response.body}');
    }
  }

  static String _getImageExtension(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'jpeg';
      case 'png':
        return 'png';
      case 'gif':
        return 'gif';
      case 'webp':
        return 'webp';
      default:
        return 'jpeg';
    }
  }
}
