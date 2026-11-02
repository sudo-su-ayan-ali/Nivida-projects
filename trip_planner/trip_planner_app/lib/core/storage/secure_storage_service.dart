import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure token & session persistence service using Android Keystore / iOS Keychain.
class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock,
            ),
          );

  static const String keyAuthToken = 'bharat_yatra_auth_token';
  static const String keyRefreshToken = 'bharat_yatra_refresh_token';
  static const String keyUserPhone = 'bharat_yatra_user_phone';

  Future<void> saveAuthTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: keyAuthToken, value: accessToken);
    await _storage.write(key: keyRefreshToken, value: refreshToken);
  }

  Future<String?> getAccessToken() async {
    return _storage.read(key: keyAuthToken);
  }

  Future<String?> getRefreshToken() async {
    return _storage.read(key: keyRefreshToken);
  }

  Future<void> saveUserPhone(String phone) async {
    await _storage.write(key: keyUserPhone, value: phone);
  }

  Future<String?> getUserPhone() async {
    return _storage.read(key: keyUserPhone);
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});
