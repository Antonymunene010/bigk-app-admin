import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _envAdminBaseUrl = String.fromEnvironment('BIGK_ADMIN_API_BASE_URL');
  static const String _envAdminServerUrl = String.fromEnvironment('BIGK_ADMIN_SERVER_URL');
  static const String _envAdminKccIdBaseUrl = String.fromEnvironment('BIGK_ADMIN_KCC_ID_BASE_URL');
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envServerUrl = String.fromEnvironment('API_SERVER_URL');
  static const String _envKccIdBaseUrl = String.fromEnvironment('KCC_ID_BASE_URL');

  // Default URLs
  static const String _localBaseUrl = 'http://localhost:8000/api/v1';
  static const String _localServerUrl = 'http://localhost:8000';
  static const String _prodBaseUrl = 'https://bigk-admin-production.up.railway.app/api/v1';
  static const String _prodServerUrl = 'https://bigk-admin-production.up.railway.app';

  // KCC ID is a SEPARATE service — always kccid-production, never bigk-admin
  static const String _prodKccIdUrl = 'https://kccid-production.up.railway.app';
  static const String _localKccIdUrl = 'http://localhost:8050';

  static String? _envValue(String key) {
    try {
      final value = dotenv.env[key];
      if (value != null && value.isNotEmpty) return value;
    } catch (_) {}
    return null;
  }

  /// Get API base URL
  static String get baseUrl {
    final v = _envValue('BIGK_ADMIN_API_BASE_URL') ??
        _envValue('API_BASE_URL');
    if (v != null) return v;
    if (_envAdminBaseUrl.isNotEmpty) return _envAdminBaseUrl;
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    return kDebugMode ? _localBaseUrl : _prodBaseUrl;
  }

  /// Get server URL without /api suffix
  static String get serverUrl {
    final v = _envValue('BIGK_ADMIN_SERVER_URL') ??
        _envValue('API_SERVER_URL');
    if (v != null) return v;
    if (_envAdminServerUrl.isNotEmpty) return _envAdminServerUrl;
    if (_envServerUrl.isNotEmpty) return _envServerUrl;
    return kDebugMode ? _localServerUrl : _prodServerUrl;
  }

  /// KCC ID base URL — always points to the kccid service, NEVER to bigk-admin
  static String get kccIdBaseUrl {
    final v = _envValue('BIGK_ADMIN_KCC_ID_BASE_URL') ??
        _envValue('KCC_ID_BASE_URL');
    if (v != null) return v;
    if (_envAdminKccIdBaseUrl.isNotEmpty) return _envAdminKccIdBaseUrl;
    if (_envKccIdBaseUrl.isNotEmpty) return _envKccIdBaseUrl;
    // Hardcoded fallback — kccid is separate from bigk-admin
    return kDebugMode ? _localKccIdUrl : _prodKccIdUrl;
  }

  /// KCC ID OAuth client id for PKCE flows
  static String get kccClientId {
    final v = _envValue('KCC_CLIENT_ID');
    if (v != null) return v;
    return const String.fromEnvironment('KCC_CLIENT_ID', defaultValue: 'bigk_admin');
  }
}
