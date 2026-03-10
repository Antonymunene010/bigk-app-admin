import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _envAdminBaseUrl = String.fromEnvironment('BIGK_ADMIN_API_BASE_URL');
  static const String _envAdminServerUrl = String.fromEnvironment('BIGK_ADMIN_SERVER_URL');
  static const String _envAdminKccIdBaseUrl = String.fromEnvironment('BIGK_ADMIN_KCC_ID_BASE_URL');
  // Environment variable overrides (set via --dart-define)
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envServerUrl = String.fromEnvironment('API_SERVER_URL');
  static const String _envKccIdBaseUrl = String.fromEnvironment('KCC_ID_BASE_URL');
  
  // Default URLs
  static const String _localBaseUrl = 'http://localhost:8000/api/v1';
  static const String _localServerUrl = 'http://localhost:8000';
  static const String _prodBaseUrl = 'https://kcc-backend-production.up.railway.app/api/v1';
  static const String _prodServerUrl = 'https://kcc-backend-production.up.railway.app';

  static String? _envValue(String key) {
    try {
      final value = dotenv.env[key];
      if (value != null && value.isNotEmpty) {
        return value;
      }
    } catch (_) {
    }

    return null;
  }
  
  /// Get API base URL - checks environment variable first, then falls back to defaults
  static String get baseUrl {
    final appSpecificDotenvValue = _envValue('BIGK_ADMIN_API_BASE_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('API_BASE_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    if (_envAdminBaseUrl.isNotEmpty) {
      return _envAdminBaseUrl;
    }

    // 1. Check for environment variable override
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    // 2. In debug mode, use localhost
    if (kDebugMode) {
      return _localBaseUrl;
    }
    // 3. In release mode, use production URL
    return _prodBaseUrl;
  }
  
  /// Get server URL without /api suffix (for constructing storage URLs)
  static String get serverUrl {
    final appSpecificDotenvValue = _envValue('BIGK_ADMIN_SERVER_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('API_SERVER_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    if (_envAdminServerUrl.isNotEmpty) {
      return _envAdminServerUrl;
    }

    // 1. Check for environment variable override
    if (_envServerUrl.isNotEmpty) {
      return _envServerUrl;
    }
    // 2. In debug mode, use localhost
    if (kDebugMode) {
      return _localServerUrl;
    }
    // 3. In release mode, use production URL
    return _prodServerUrl;
  }

  static String get kccIdBaseUrl {
    final appSpecificDotenvValue = _envValue('BIGK_ADMIN_KCC_ID_BASE_URL');
    if (appSpecificDotenvValue != null) {
      return appSpecificDotenvValue;
    }

    final dotenvValue = _envValue('KCC_ID_BASE_URL');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    if (_envAdminKccIdBaseUrl.isNotEmpty) {
      return _envAdminKccIdBaseUrl;
    }

    if (_envKccIdBaseUrl.isNotEmpty) {
      return _envKccIdBaseUrl;
    }

    return serverUrl;
  }
  
  /// KCC ID OAuth client id for PKCE flows
  static String get kccClientId {
    final dotenvValue = _envValue('KCC_CLIENT_ID');
    if (dotenvValue != null) {
      return dotenvValue;
    }

    return const String.fromEnvironment('KCC_CLIENT_ID', defaultValue: 'bigk_admin');
  }
}
