import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Session storage. The token lives in the Keychain (iOS) / Keystore-backed
/// storage (Android); the display name/email/role stay in preferences.
class TokenStorage {
  static const _keyToken = 'auth_token';
  static const _keyExpiry = 'auth_expires_at';
  static const _keyRefreshedAt = 'auth_refreshed_at';
  static const _keyName = 'user_name';
  static const _keyEmail = 'user_email';
  static const _keyRole = 'user_role';
  static const _keyInstalled = 'app_installed_v1';

  static const _secure = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static String? _cachedToken;
  static bool _ready = false;

  /// First run after install: the iOS Keychain survives uninstall, so wipe any
  /// leftover session. Also moves a token saved by older app versions out of prefs.
  static Future<void> _init() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    try {
      if (prefs.getBool(_keyInstalled) != true) {
        final legacy = prefs.getString(_keyToken);
        await _secure.deleteAll();
        if (legacy != null) await _secure.write(key: _keyToken, value: legacy);
        await prefs.setBool(_keyInstalled, true);
      }
      final legacy = prefs.getString(_keyToken);
      if (legacy != null) {
        await _secure.write(key: _keyToken, value: legacy);
        await prefs.remove(_keyToken);
      }
      _cachedToken = await _secure.read(key: _keyToken);
    } catch (_) {
      // Secure storage can fail on some devices (OS restores, broken keystore):
      // fall back to the copy kept in app-private preferences, if any.
      _cachedToken = prefs.getString(_keyToken);
    }
    _ready = true;
  }

  static Future<void> save({
    required String token,
    required String name,
    required String email,
    required String role,
    String? expiresAt,
  }) async {
    await _init();
    final prefs = await SharedPreferences.getInstance();
    await _writeToken(prefs, token);
    await prefs.setString(_keyName, name);
    await prefs.setString(_keyEmail, email);
    await prefs.setString(_keyRole, role);
    if (expiresAt != null) await prefs.setString(_keyExpiry, expiresAt);
    await prefs.setString(_keyRefreshedAt, DateTime.now().toUtc().toIso8601String());
  }

  /// Replace just the token after a session refresh.
  static Future<void> updateToken(String token, String? expiresAt) async {
    await _init();
    final prefs = await SharedPreferences.getInstance();
    await _writeToken(prefs, token);
    if (expiresAt != null) await prefs.setString(_keyExpiry, expiresAt);
    await prefs.setString(_keyRefreshedAt, DateTime.now().toUtc().toIso8601String());
  }

  /// Keystore first; if this device's keystore is broken, keep the session in
  /// app-private preferences rather than failing sign-in.
  static Future<void> _writeToken(SharedPreferences prefs, String token) async {
    _cachedToken = token;
    try {
      await _secure.write(key: _keyToken, value: token);
      await prefs.remove(_keyToken);
    } catch (_) {
      await prefs.setString(_keyToken, token);
    }
  }

  static Future<String?> getToken() async {
    await _init();
    return _cachedToken;
  }

  /// When the stored session stops working (null for sessions from older versions).
  static Future<DateTime?> expiresAt() async {
    final prefs = await SharedPreferences.getInstance();
    return DateTime.tryParse(prefs.getString(_keyExpiry) ?? '');
  }

  static Future<DateTime?> lastRefreshed() async {
    final prefs = await SharedPreferences.getInstance();
    return DateTime.tryParse(prefs.getString(_keyRefreshedAt) ?? '');
  }

  static Future<bool> hasUser() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail) != null;
  }

  static Future<Map<String, String?>> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'name': prefs.getString(_keyName),
      'email': prefs.getString(_keyEmail),
      'role': prefs.getString(_keyRole),
    };
  }

  static Future<void> clear() async {
    await _init();
    _cachedToken = null;
    try {
      await _secure.delete(key: _keyToken);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    for (final k in [_keyToken, _keyExpiry, _keyRefreshedAt, _keyName, _keyEmail, _keyRole]) {
      await prefs.remove(k);
    }
  }
}
