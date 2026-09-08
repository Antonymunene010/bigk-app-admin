import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Admin authentication session
class AdminSession {
  final String token;
  final String? refreshToken;
  final String? idToken;
  final String email;
  final String name;
  final String role;
  final List<String> permissions;
  final DateTime expiresAt;

  AdminSession({
    required this.token,
    this.refreshToken,
    this.idToken,
    required this.email,
    required this.name,
    required this.role,
    this.permissions = const [],
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isSuperAdmin {
    final r = role.toLowerCase().trim();
    return r == 'super_admin' || r == 'platform_owner';
  }
  bool get canManageAdmins => hasPermission('admins:manage');
  bool get canViewAdmins => hasPermission('admins:view');

  bool get canViewUsers => hasPermission('users:view');
  bool get canEditUsers => hasPermission('users:edit');
  bool get canSuspendUsers => hasPermission('users:suspend');

  bool get canViewWallets => hasPermission('wallets:view');
  bool get canViewTransactions => hasPermission('transactions:view');
  bool get canFreezeTransactions => hasPermission('transactions:freeze');
  bool get canExecuteAdjustments => hasPermission('adjustments:execute');

  bool get canManageCampaigns => hasPermission('campaigns:manage');
  bool get canDistributeRewards => hasPermission('rewards:distribute');

  bool get canCustomizeRoles => hasPermission('roles:customize');
  bool get canManageSettings => hasPermission('settings:manage');

  /// Check if user has a specific permission
  bool hasPermission(String permission) {
    if (isSuperAdmin) return true;
    return permissions.contains(permission);
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'refreshToken': refreshToken,
    'idToken': idToken,
    'email': email,
    'name': name,
    'role': role,
    'permissions': permissions,
    'expiresAt': expiresAt.toIso8601String(),
  };

  factory AdminSession.fromJson(Map<String, dynamic> json) => AdminSession(
    token: json['token'] as String,
    refreshToken: json['refreshToken'] as String?,
    idToken: json['idToken'] as String?,
    email: json['email'] as String,
    name: json['name'] as String,
    role: json['role'] as String,
    permissions: (json['permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    expiresAt: DateTime.parse(json['expiresAt'] as String),
  );
}

class KccIdTokens {
  const KccIdTokens({
    required this.accessToken,
    this.refreshToken,
    this.idToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
  final DateTime expiresAt;
}

/// Service for admin authentication.
class AdminAuthService {
  static final AdminAuthService _instance = AdminAuthService._internal();
  factory AdminAuthService() => _instance;
  AdminAuthService._internal();

  static const _sessionKey = 'admin_session';
  static const _defaultScope = 'openid profile email';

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
    final prefs = await SharedPreferences.getInstance();
    final rawSession = prefs.getString(_sessionKey);
    if (rawSession == null || rawSession.isEmpty) {
      _currentSession = null;
      return null;
    }

    final decoded = jsonDecode(rawSession) as Map<String, dynamic>;
    final session = AdminSession.fromJson(decoded);
    if (session.isExpired) {
      await clearSession();
      return null;
    }

    _currentSession = session;
    return session;
  }

  /// Login with email and password
  Future<AdminSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final tokenResult = await _loginWithKccId(
        identifier: email,
        password: password,
      );

      // Fetch admin profile from BigK backend
      final profileResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/admin/profile'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${tokenResult.accessToken}',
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

      final session = AdminSession(
        token: tokenResult.accessToken,
        refreshToken: tokenResult.refreshToken,
        idToken: tokenResult.idToken,
        email: adminData['email'] as String? ?? email,
        name: adminData['name'] as String? ?? 'Admin User',
        role: adminData['role'] as String? ?? 'super_admin',
        permissions: (adminData['permissions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        expiresAt: tokenResult.expiresAt,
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

  Future<void> _saveSession(AdminSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<KccIdTokens> _loginWithKccId({
    required String identifier,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.kccIdBaseUrl}/kccid/v1/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'identifier': identifier,
        'password': password,
        'client_id': ApiConfig.kccClientId,
        'scope': _defaultScope,
      }),
    ).timeout(const Duration(seconds: 30));

    final responseBody = response.body.isNotEmpty
        ? jsonDecode(response.body) as Map<String, dynamic>
        : <String, dynamic>{};

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        responseBody['message'] ??
            responseBody['error_description'] ??
            responseBody['error'] ??
            'Login failed',
      );
    }

    return _parseTokenResponse(responseBody);
  }

  KccIdTokens _parseTokenResponse(Map<String, dynamic> response) {
    final accessToken = response['access_token'] as String?;
    final refreshToken = response['refresh_token'] as String?;
    final idToken = response['id_token'] as String?;
    final expiresIn = response['expires_in'] as int?;

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Invalid token response');
    }

    return KccIdTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      idToken: idToken,
      expiresAt: DateTime.now().add(Duration(seconds: expiresIn ?? 3600)),
    );
  }
}
