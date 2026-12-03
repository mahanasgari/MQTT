import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Auth tokens live in platform secure storage (P2-01).
/// Device LAN/path prefs remain in SharedPreferences.
class SecureStorage {
  SecureStorage._();

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _phoneKey = 'phone';
  static const _onboardingDoneKey = 'onboarding_done';
  static const _pendingClaimKey = 'pending_claim_query';

  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static Future<SharedPreferences> get _prefs async =>
      SharedPreferences.getInstance();

  static Future<void> _migrateLegacyTokensIfNeeded() async {
    final existing = await _secure.read(key: _accessTokenKey);
    if (existing != null && existing.isNotEmpty) return;
    final prefs = await _prefs;
    final access = prefs.getString(_accessTokenKey);
    final refresh = prefs.getString(_refreshTokenKey);
    final phone = prefs.getString(_phoneKey);
    if (access == null || refresh == null || phone == null) return;
    await Future.wait([
      _secure.write(key: _accessTokenKey, value: access),
      _secure.write(key: _refreshTokenKey, value: refresh),
      _secure.write(key: _phoneKey, value: phone),
      prefs.remove(_accessTokenKey),
      prefs.remove(_refreshTokenKey),
      prefs.remove(_phoneKey),
    ]);
  }

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required String phone,
  }) async {
    await Future.wait([
      _secure.write(key: _accessTokenKey, value: accessToken),
      _secure.write(key: _refreshTokenKey, value: refreshToken),
      _secure.write(key: _phoneKey, value: phone),
    ]);
    // Drop any legacy plaintext copies.
    final prefs = await _prefs;
    await Future.wait([
      prefs.remove(_accessTokenKey),
      prefs.remove(_refreshTokenKey),
      prefs.remove(_phoneKey),
    ]);
  }

  static Future<String?> get accessToken async {
    await _migrateLegacyTokensIfNeeded();
    return _secure.read(key: _accessTokenKey);
  }

  static Future<String?> get refreshToken async {
    await _migrateLegacyTokensIfNeeded();
    return _secure.read(key: _refreshTokenKey);
  }

  static Future<String?> get phone async {
    await _migrateLegacyTokensIfNeeded();
    return _secure.read(key: _phoneKey);
  }

  static Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _secure.write(key: _accessTokenKey, value: accessToken),
      _secure.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  static Future<void> clear() async {
    await Future.wait([
      _secure.delete(key: _accessTokenKey),
      _secure.delete(key: _refreshTokenKey),
      _secure.delete(key: _phoneKey),
    ]);
    final prefs = await _prefs;
    await Future.wait([
      prefs.remove(_accessTokenKey),
      prefs.remove(_refreshTokenKey),
      prefs.remove(_phoneKey),
      // Keep onboarding_done so returning users skip the tour.
    ]);
  }

  static Future<bool> get onboardingDone async {
    final prefs = await _prefs;
    return prefs.getBool(_onboardingDoneKey) ?? false;
  }

  static Future<void> setOnboardingDone(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(_onboardingDoneKey, value);
  }

  /// Persist claim deep-link query (`serial=…&token=…`) across login (P2-09).
  static Future<void> savePendingClaimQuery(String query) async {
    final prefs = await _prefs;
    await prefs.setString(_pendingClaimKey, query);
  }

  static Future<String?> pendingClaimQuery() async {
    final prefs = await _prefs;
    return prefs.getString(_pendingClaimKey);
  }

  static Future<void> clearPendingClaimQuery() async {
    final prefs = await _prefs;
    await prefs.remove(_pendingClaimKey);
  }

  static String _lanIpKey(String serial) => 'lan_ip_$serial';
  static String _localTokenKey(String serial) => 'device_token_$serial';

  static Future<void> saveDeviceLanIp(String serial, String ip) async {
    final prefs = await _prefs;
    await prefs.setString(_lanIpKey(serial), ip);
  }

  static Future<String?> deviceLanIp(String serial) async {
    final prefs = await _prefs;
    return prefs.getString(_lanIpKey(serial));
  }

  static Future<void> clearDeviceLanIp(String serial) async {
    final prefs = await _prefs;
    await prefs.remove(_lanIpKey(serial));
  }

  static Future<void> saveDeviceLocalToken(String serial, String token) async {
    final prefs = await _prefs;
    await prefs.setString(_localTokenKey(serial), token);
  }

  static Future<String?> deviceLocalToken(String serial) async {
    final prefs = await _prefs;
    return prefs.getString(_localTokenKey(serial));
  }

  static String _lastPathKey(String serial) => 'last_path_$serial';
  static String _preferredPathKey(String serial) => 'preferred_path_$serial';

  /// Persist last successful control path: softAp | lan | cloud
  static Future<void> saveLastControlPath(String serial, String path) async {
    final prefs = await _prefs;
    await prefs.setString(_lastPathKey(serial), path);
  }

  static Future<String?> lastControlPath(String serial) async {
    final prefs = await _prefs;
    return prefs.getString(_lastPathKey(serial));
  }

  /// User preference: auto | softAp | lan | cloud
  static Future<void> savePreferredControlPath(
    String serial,
    String path,
  ) async {
    final prefs = await _prefs;
    if (path == 'auto') {
      await prefs.remove(_preferredPathKey(serial));
      return;
    }
    await prefs.setString(_preferredPathKey(serial), path);
  }

  static Future<String?> preferredControlPath(String serial) async {
    final prefs = await _prefs;
    return prefs.getString(_preferredPathKey(serial));
  }
}
