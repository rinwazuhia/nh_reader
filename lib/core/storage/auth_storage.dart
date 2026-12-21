import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AuthMode { none, apiKey, userToken }

class AuthStorage {
  static const _keyMode = 'nh_auth_mode';
  static const _keyApiKey = 'nh_api_key';
  static const _keyAccessToken = 'nh_access_token';
  static const _keyRefreshToken = 'nh_refresh_token';

  final FlutterSecureStorage _secureStorage;
  final Map<String, String> _memoryFallback = {};

  AuthStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      // Fallback safely to in-memory map in headless/test environments.
    }
  }

  Future<String?> _read(String key) async {
    try {
      final val = await _secureStorage.read(key: key);
      if (val != null) {
        _memoryFallback[key] = val;
        return val;
      }
    } catch (_) {
      // Ignore secure storage platform errors in tests.
    }
    return _memoryFallback[key];
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // Ignore secure storage platform errors in tests.
    }
  }

  Future<AuthMode> getAuthMode() async {
    final raw = await _read(_keyMode);
    switch (raw) {
      case 'apiKey':
        return AuthMode.apiKey;
      case 'userToken':
        return AuthMode.userToken;
      default:
        return AuthMode.none;
    }
  }

  Future<String?> getApiKey() => _read(_keyApiKey);
  Future<String?> getAccessToken() => _read(_keyAccessToken);
  Future<String?> getRefreshToken() => _read(_keyRefreshToken);

  Future<String?> getAuthorizationHeader() async {
    final mode = await getAuthMode();
    if (mode == AuthMode.apiKey) {
      final key = await getApiKey();
      if (key != null && key.isNotEmpty) return 'Key $key';
    } else if (mode == AuthMode.userToken) {
      final token = await getAccessToken();
      if (token != null && token.isNotEmpty) return 'User $token';
    }
    return null;
  }

  Future<void> saveApiKey(String apiKey) async {
    await _write(_keyMode, 'apiKey');
    await _write(_keyApiKey, apiKey.trim());
    await _delete(_keyAccessToken);
    await _delete(_keyRefreshToken);
  }

  Future<void> saveUserTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _write(_keyMode, 'userToken');
    await _write(_keyAccessToken, accessToken.trim());
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _write(_keyRefreshToken, refreshToken.trim());
    }
    await _delete(_keyApiKey);
  }

  Future<void> clearAuth() async {
    await _delete(_keyMode);
    await _delete(_keyApiKey);
    await _delete(_keyAccessToken);
    await _delete(_keyRefreshToken);
  }
}
