import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for session token persistence.
///
/// Passwords must never be passed to or stored in a [TokenStorage].
abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

/// Safe in-memory token store used by tests. It does not persist across restarts.
class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<void> deleteToken() async {
    _token = null;
  }
}

/// Platform-backed secure token storage powered by `flutter_secure_storage`.
///
/// Platform guarantees differ:
/// - Android: RSA-OAEP + AES-GCM cipher backed by the Android Keystore
///   (requires Android SDK 23+; the project's Flutter default minSdk is 24).
/// - Windows: AES-GCM encrypted files with the key kept in Windows Credential
///   Manager (building Windows plugins requires Visual Studio C++ ATL tools).
/// - Web: WebCrypto-encrypted IndexedDB; only available on HTTPS or localhost.
///   It is NOT equivalent to an OS keystore and remains vulnerable to XSS.
/// - iOS/macOS: Keychain; Linux: libsecret.
///
/// Only the JWT access token is stored here. Never store passwords.
class SecureTokenStorage implements TokenStorage {
  static const String tokenKey = 'cybershield_auth_access_token_v1';

  final FlutterSecureStorage storage;

  SecureTokenStorage({this.storage = const FlutterSecureStorage()});

  @override
  Future<String?> readToken() async {
    final token = await storage.read(key: tokenKey);
    if (token == null || token.isEmpty) {
      return null;
    }
    return token;
  }

  @override
  Future<void> writeToken(String token) {
    return storage.write(key: tokenKey, value: token);
  }

  @override
  Future<void> deleteToken() {
    return storage.delete(key: tokenKey);
  }
}
