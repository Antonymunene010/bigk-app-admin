import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Admin authentication session
class AdminSession {
  final String token;
  final String email;
  final String name;
  final String role;
  final DateTime expiresAt;

  AdminSession({
    required this.token,
    required this.email,
    required this.name,
    required this.role,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isSuperAdmin => role == 'super_admin';
  
  /// Check if user has a specific permission
  bool hasPermission(String permission) {
    return isSuperAdmin;
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'email': email,
    'name': name,
    'role': role,
    'expiresAt': expiresAt.toIso8601String(),
  };

  factory AdminSession.fromJson(Map<String, dynamic> json) => AdminSession(
    token: json['token'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    role: json['role'] as String,
    expiresAt: DateTime.parse(json['expiresAt'] as String),
  );
}

/// Service for admin authentication
class AdminAuthService {
  static final AdminAuthService _instance = AdminAuthService._internal();
  factory AdminAuthService() => _instance;
  AdminAuthService._internal();

  static const String _sessionKey = 'admin_session';
  
  AdminSession? _currentSession;
  
  /// Callback to be called when authentication fails (401 error)
  /// Set this in main.dart to handle forced logout
  static void Function()? onAuthFailure;
  
  /// Get current session
  AdminSession? get currentSession => _currentSession;
  
  /// Check if user is authenticated
  bool get isAuthenticated => _currentSession != null && !_currentSession!.isExpired;
  
  /// Handle authentication failure - clear session and notify
  Future<void> handleAuthFailure() async {
    debugPrint('[AdminAuth] Authentication failure - clearing session');
    await clearSession();
    onAuthFailure?.call();
  }

  /// Load saved session from storage
  Future<AdminSession?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionJson = prefs.getString(_sessionKey);
      
      if (sessionJson == null) return null;
      
      final session = AdminSession.fromJson(jsonDecode(sessionJson));
      
      if (session.isExpired) {
        await clearSession();
        return null;
      }
      
      _currentSession = session;
      return session;
    } catch (e) {
      debugPrint('[AdminAuth] Failed to load session: $e');
      return null;
    }
  }

  /// Login with email and password
  Future<AdminSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final codeVerifier = _generateCodeVerifier();

      final authorizeResponse = await http.post(
        Uri.parse('${ApiConfig.serverUrl}/kcc-id/authorize'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'identifier': email,
          'password': password,
          'client_id': ApiConfig.kccClientId,
          'code_challenge': codeVerifier,
          'code_challenge_method': 'plain',
          'scope': 'openid profile email',
        }),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Connection timed out. Please check your internet connection and try again.');
        },
      );

      if (authorizeResponse.statusCode < 200 || authorizeResponse.statusCode >= 300) {
        final error = jsonDecode(authorizeResponse.body) as Map<String, dynamic>;
        throw Exception(error['message'] ?? error['error_description'] ?? 'Login failed');
      }

      final authorizeData = jsonDecode(authorizeResponse.body) as Map<String, dynamic>;
      final authCode = authorizeData['code'] as String?;
      if (authCode == null || authCode.isEmpty) {
        throw Exception('Missing authorization code');
      }

      final tokenResponse = await http.post(
        Uri.parse('${ApiConfig.serverUrl}/kcc-id/token'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'grant_type': 'authorization_code',
          'client_id': ApiConfig.kccClientId,
          'code': authCode,
          'code_verifier': codeVerifier,
        }),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Connection timed out. Please check your internet connection and try again.');
        },
      );

      if (tokenResponse.statusCode < 200 || tokenResponse.statusCode >= 300) {
        final error = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
        throw Exception(error['message'] ?? error['error_description'] ?? 'Login failed');
      }

      final tokenData = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
      final accessToken = tokenData['access_token'] as String?;
      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Missing access token');
      }

      final profileResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/admin/profile'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      ).timeout(const Duration(seconds: 30));

      if (profileResponse.statusCode < 200 || profileResponse.statusCode >= 300) {
        final error = jsonDecode(profileResponse.body) as Map<String, dynamic>;
        throw Exception(error['message'] ?? 'Failed to load admin profile');
      }

      final profileData = jsonDecode(profileResponse.body) as Map<String, dynamic>;
      final adminData = profileData['admin'] as Map<String, dynamic>?;
      if (adminData == null) {
        throw Exception('Invalid admin profile response');
      }

      final expiresIn = tokenData['expires_in'] as int? ?? 3600;
      final session = AdminSession(
        token: accessToken,
        email: adminData['email'] as String? ?? email,
        name: adminData['name'] as String? ?? 'Admin User',
        role: adminData['role'] as String? ?? 'super_admin',
        expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
      );

      await _saveSession(session);
      _currentSession = session;

      return session;
    } on http.ClientException catch (e) {
      debugPrint('[AdminAuth] Network error: $e');
      throw Exception('Network error. Please check your internet connection.');
    } catch (e) {
      debugPrint('[AdminAuth] Login error: $e');
      rethrow;
    }
  }

  /// Save session to storage
  Future<void> _saveSession(AdminSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  /// Clear session (logout)
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentSession = null;
  }

  /// Logout
  Future<void> logout() async {
    if (_currentSession != null) {
      try {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/admin/logout'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer ${_currentSession!.token}',
          },
        );
      } catch (e) {
        debugPrint('[AdminAuth] Logout API call failed: $e');
      }
    }
    
    await clearSession();
  }

  String _generateCodeVerifier() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final random = Random.secure();
    final values = List<int>.generate(64, (_) => random.nextInt(chars.length));
    return values.map((idx) => chars[idx]).join();
  }
}
