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
  static const String _prodBaseUrl = 'https://api.bigkpay.com/api/v1';
  static const String _prodServerUrl = 'https://api.bigkpay.com';
  static const String _uatBaseUrl = 'https://uat-api.bigkpay.com/api/v1';
  static const String _uatServerUrl = 'https://uat-api.bigkpay.com';

  // KCC ID is a SEPARATE service — always kccid-production, never bigk-admin
  static const String _prodKccIdUrl = 'https://auth.bigkpay.com';
  static const String _uatKccIdUrl = 'https://uat-auth.bigkpay.com';
  static const String _localKccIdUrl = 'http://localhost:8050';

  static bool get _isUatHost {
    if (!kIsWeb) return false;
    try {
      final host = Uri.base.host.toLowerCase();
      return host.startsWith('uat-') || host.contains('.uat.') || host.startsWith('uat.');
    } catch (_) {
      return false;
    }
  }

  static String? _envValue(String key) {
    try {
      final value = dotenv.env[key];
      if (value != null && value.isNotEmpty) return value;
    } catch (_) {}
    return null;
  }

  /// Get API base URL
  static String get baseUrl {
    if (_envAdminBaseUrl.isNotEmpty) return _envAdminBaseUrl;
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (_isUatHost) return _uatBaseUrl;
    final v = _envValue('BIGK_ADMIN_API_BASE_URL') ??
        _envValue('API_BASE_URL');
    if (v != null) return v;
    return kDebugMode ? _localBaseUrl : _prodBaseUrl;
  }

  /// Get server URL without /api suffix
  static String get serverUrl {
    if (_envAdminServerUrl.isNotEmpty) return _envAdminServerUrl;
    if (_envServerUrl.isNotEmpty) return _envServerUrl;
    if (_isUatHost) return _uatServerUrl;
    final v = _envValue('BIGK_ADMIN_SERVER_URL') ??
        _envValue('API_SERVER_URL');
    if (v != null) return v;
    return kDebugMode ? _localServerUrl : _prodServerUrl;
  }

  /// KCC ID base URL — always points to the kccid service, NEVER to bigk-admin
  static String get kccIdBaseUrl {
    if (_envAdminKccIdBaseUrl.isNotEmpty) return _envAdminKccIdBaseUrl;
    if (_envKccIdBaseUrl.isNotEmpty) return _envKccIdBaseUrl;
    if (_isUatHost) return _uatKccIdUrl;
    final v = _envValue('BIGK_ADMIN_KCC_ID_BASE_URL') ??
        _envValue('KCC_ID_BASE_URL');
    if (v != null) return v;
    // Hardcoded fallback — kccid is separate from bigk-admin
    return kDebugMode ? _localKccIdUrl : _prodKccIdUrl;
  }

  /// KCC ID OAuth client id for PKCE flows
  static String get kccClientId {
    const fromEnv = String.fromEnvironment('KCC_CLIENT_ID');
    if (fromEnv.isNotEmpty) return fromEnv;
    final v = _envValue('KCC_CLIENT_ID');
    if (v != null) return v;
    return 'bigk_admin';
  }
}
